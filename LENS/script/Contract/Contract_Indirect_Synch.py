import optparse
import os
import yaml
import random as rand
import math

# Implementation Import
from configuration import CONF
import re

def extract_block(template, tag):
    m = re.search(r"{0}_BEGIN\n?(.*?){0}_END".format(tag), template, re.DOTALL)
    if m is None:
        raise ValueError("{}_BEGIN/_END markers not found".format(tag))
    return m.group(1)


def contract_seq_ct():

    with open("script/VerilogTemplate/Contract_Indirect.v", 'r') as verilog_template:
        verilog_temp = verilog_template.read()

    verilog = extract_block(verilog_temp, "CONTRACT_SPECIFICATION")


    # Pipeline Drain Method
    if CONF.experimentalParameters["PipelineDrain"] == "out-of-order":
        rob_block = extract_block(verilog_temp, "ROB_RECORDING")
        verilog = verilog.replace("ROB_RECORDING_PLACEHOLDER", rob_block)
    else:
        verilog = verilog.replace("ROB_RECORDING_PLACEHOLDER", "")

    # Contract Observation
    contract = ""
    for sig in CONF.contract["contractObservation"]:
        contract_block = extract_block(verilog_temp, "CONTRACT_TEMPLATE")
        cond = ""
        if (len(sig["condition"]) > 0):
            for condition in sig["condition"]:
                cond += f"\\gate.{condition["dataSignal"]} == {condition["condition"]} && "
                cond += f"\\gold.{condition["dataSignal"]} == {condition["condition"]} && "
        equiv = "\\gate." + sig["dataSignal"] + " != " + "\\gold." + sig["dataSignal"]

        contract_block = contract_block.replace("CONTRACT_CONDITION", cond)
        contract_block = contract_block.replace("CONTRACT_EQUIVALENCE", equiv)

        contract += contract_block + "\n\n"


    verilog = verilog.replace("CONTRACT_TEMPLATE_PLACEHOLDER", contract)


    # Order matters: MITER_TOPMODULE must come before TOPMODULE
    replacements = [
        ("CLOCK", CONF.microArchitecture["clock"]), 
        ("RESET", CONF.microArchitecture["reset"]), 
        ("GATE_RETIREMENT_PREDICATE", "\\gate." + CONF.contract["retirementPredicate"]["dataSignal"]),
        ("GOLD_RETIREMENT_PREDICATE", "\\gold." + CONF.contract["retirementPredicate"]["dataSignal"]),
        ("GATE_ROB_RECORDING", "\\gate." + CONF.microArchitecture["ROB"]["tailSignal"]),
        ("GOLD_ROB_RECORDING", "\\gold." + CONF.microArchitecture["ROB"]["tailSignal"]),
        
    ]



    for placeholder, value in replacements:
        verilog = verilog.replace(placeholder, value)


    # Synchronization Method
    if CONF.experimentalParameters["Synch_level"] == "HighLevelClock":
        verilog = verilog.replace("SYNCHRONIZATION", "stall")
    else:
        verilog = verilog.replace("SYNCHRONIZATION", "stuttering")

    rob_recording = "GATE_ROB_TAIL_rec <= 0; \n"
    rob_recording += "GOLD_ROB_TAIL_rec <= 0; \n"


    # Synchronization Method
    if CONF.experimentalParameters["PipelineDrain"] == "out-of-order":
        verilog = verilog.replace("ROB_RECORDING_SIGNAL", rob_recording)
    else:
        verilog = verilog.replace("ROB_RECORDING_SIGNAL", "")


    return verilog