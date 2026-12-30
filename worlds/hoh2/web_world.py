from typing import ClassVar

from BaseClasses import Tutorial
from worlds.AutoWorld import WebWorld

from .options import option_groups, option_presets


class HoH2WebWorld(WebWorld):
    game = "Heroes of Hammerwatch 2"
    theme = "stone"

    setup_en = Tutorial(
        "Multiworld Setup Guide",
        "A guide to setting up Heroes of Hammerwatch 2 for Archipelago MultiWorld.",
        "English",
        "setup_en.md",
        "setup/en",
        ["BallisticPman"],
    )

    tutorials: ClassVar[list[Tutorial]] = [setup_en]
    option_groups = option_groups
    options_presets = option_presets
