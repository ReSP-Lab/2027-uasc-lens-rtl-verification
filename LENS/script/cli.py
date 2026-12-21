

from typing import Annotated
import typer

@app.command()
def generate_contract(
    config: Annotated[str, typer.Argument(help="Path to the .yaml configuration file")] = "user/configuration/simpleooo.yaml",
    verbose: Annotated[bool, typer.Option("-v", "--verbose", help="Verbose output")] = False,
):
    argv = ["-c", config]
    if verbose:
        argv.append("-v")

    ContractGeneration.ContractGeneration_main(argv)
    return 0

@app.command()
def generate_verification(
    config: Annotated[str, typer.Argument(help="Path to the .yaml configuration file")] = "user/configuration/simpleooo.yaml",
    verbose: Annotated[bool, typer.Option("-v", "--verbose", help="Verbose output")] = False,
):
    argv = ["-c", config]
    if verbose:
        argv.append("-v")

    ContractGeneration.ContractGeneration_main(argv)
    return 0


if __name__ == "__main__":
    app()