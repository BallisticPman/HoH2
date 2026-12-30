from worlds.LauncherComponents import Component, Type, components, launch


def run_client(*args: str) -> None:
    from .client import launch_client

    launch(launch_client, name="Heroes of Hammerwatch 2 Client", args=args)


components.append(
    Component(
        "Heroes of Hammerwatch 2 Client",
        func=run_client,
        game_name="Heroes of Hammerwatch 2",
        component_type=Type.CLIENT,
        supports_uri=True,
    )
)
