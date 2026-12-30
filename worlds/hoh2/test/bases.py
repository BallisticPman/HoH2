from test.bases import WorldTestBase

from ..world import HoH2World


class HoH2TestBase(WorldTestBase):
    game = "Heroes of Hammerwatch 2"
    world: HoH2World
