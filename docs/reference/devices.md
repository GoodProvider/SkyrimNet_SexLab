# BondagePanel devices

Every device BondagePanel lists from its file catalog, laid out the way the panel's nested pulldowns show it. Generated from `SKSE/Plugins/SkyrimNet_SexLab/bondage/group-devices.json` with the same tree rules as `bondageDeviceTree` / `bondageLeafLabels` in `PrismaUI/views/SkyrimNet_SexLab/index.html`.

- **Devices in file:** 750 (plugins: `Devious Devices - Expansion.esm`, `Devious Devices - Integration.esm`)
- **Live catalog:** when Devious Devices NG `LoadAPI` succeeds, C++ overlays `GetDatabase()` (`SKSE_Source/src/BondageCatalog.cpp`). That catalog depends on the load order and can add devices that the file lacks (for example some armbinders), so in-game lists can differ from this page.
- **Piercing Vaginal** has no entries in the file, and the file lists only the Pear of Anguish plugs. The file was built from lockable devices, and standard plugs and vaginal piercings have no `zad_Lockable` keyword (the belt holds them). The live catalog does not filter on `lockable`, so soul gem, inflatable and other plugs and the piercings appear only from it.
- **Tree rules:** at most 20 items per menu (19 at the top, because of the `none` row). Over that, a group is split by material, then by color, then by the first leftover word in the name, then into alphabetical chunks. A leaf shows its short panel label, then the full name when it differs, then the device id (`plugin:0xlocal`). The count after each branch is the number of devices under it.

## Summary

| Group | Devices |
|-------|--------:|
| [Blindfold](#blindfold) | 13 |
| [Gag](#gag) | 100 |
| [Hood](#hood) | 65 |
| [Collar](#collar) | 79 |
| [Piercing Nipple](#piercing-nipple) | 6 |
| [Body](#body) | 141 |
| [Arms](#arms) | 83 |
| [Belt](#belt) | 20 |
| [Piercing Vaginal](#piercing-vaginal) | 0 |
| [Plug Vaginal](#plug-vaginal) | 6 |
| [Plug Anal](#plug-anal) | 8 |
| [Legs](#legs) | 23 |
| [Boots](#boots) | 65 |
| [Suit](#suit) | 141 |
| **Total** | **750** |

## Keyword → group (live catalog)

The live catalog sorts each device into a group by its `zad_Devious*` keyword (`kKeywordGroups` in `BondageCatalog.cpp`). The first match wins.

| Keyword | Group |
|---------|-------|
| `zad_DeviousHood` | Hood |
| `zad_DeviousBlindfold` | Blindfold |
| `zad_DeviousGagPanel` | Gag |
| `zad_DeviousGagLarge` | Gag |
| `zad_DeviousGag` | Gag |
| `zad_DeviousCollar` | Collar |
| `zad_DeviousPiercingsNipple` | Piercing Nipple |
| `zad_DeviousBra` | Body |
| `zad_DeviousHarness` | Body |
| `zad_DeviousCorset` | Body |
| `zad_DeviousArmbinderElbow` | Arms |
| `zad_DeviousArmbinder` | Arms |
| `zad_DeviousElbowTie` | Arms |
| `zad_DeviousYokeBB` | Arms |
| `zad_DeviousYoke` | Arms |
| `zad_DeviousCuffsFront` | Arms |
| `zad_DeviousArmCuffs` | Arms |
| `zad_DeviousBondageMittens` | Arms |
| `zad_DeviousGloves` | Arms |
| `zad_DeviousBelt` | Belt |
| `zad_DeviousPiercingsVaginal` | Piercing Vaginal |
| `zad_DeviousPlugVaginal` | Plug Vaginal |
| `zad_DeviousPlugAnal` | Plug Anal |
| `zad_DeviousPlug` | Plug Anal |
| `zad_DeviousAnkleShackles` | Legs |
| `zad_DeviousLegCuffs` | Legs |
| `zad_DeviousBoots` | Boots |
| `zad_DeviousStraitJacket` | Suit |
| `zad_DeviousHobbleSkirt` | Suit |
| `zad_DeviousPetSuit` | Suit |
| `zad_DeviousSuit` | Suit |
| `zad_DeviousHeavyBondage` | Arms |

## Blindfold

- Black Ebonite Hood `Devious Devices - Expansion.esm:0x3d2d7`
- Black Leather Hood `Devious Devices - Expansion.esm:0x3d850`
- Black Rope Blindfold `Devious Devices - Expansion.esm:0x592c0`
- Heavy Leather Blindfold (Black) `Devious Devices - Expansion.esm:0xa100dc`
- Heavy Leather Blindfold (Red) `Devious Devices - Expansion.esm:0xa100de`
- Heavy Leather Blindfold (White) `Devious Devices - Expansion.esm:0xa100e0`
- Red Ebonite Hood `Devious Devices - Expansion.esm:0x12ce`
- Red Leather Hood `Devious Devices - Expansion.esm:0x5850e`
- Red Rope Blindfold `Devious Devices - Expansion.esm:0x592bf`
- Rope Blindfold `Devious Devices - Expansion.esm:0x4816c`
- White Ebonite Hood `Devious Devices - Expansion.esm:0x12d0`
- White Leather Hood `Devious Devices - Expansion.esm:0xd65`
- White Rope Blindfold `Devious Devices - Expansion.esm:0x592be`

## Gag

- **bone** (3)
  - Black Bone Gag `Devious Devices - Expansion.esm:0x4f919`
  - Pink Bone Gag `Devious Devices - Expansion.esm:0x4f921`
  - Red Bone Gag `Devious Devices - Expansion.esm:0x4f923`
- **ebonite** (34)
  - **black** (11)
    - Face Mask — Black Ebonite Face Mask `Devious Devices - Expansion.esm:0x49c80`
    - Large Ball Harness — Black Ebonite Gag (Large Ball) (Harness) `Devious Devices - Expansion.esm:0x47c07`
    - Large Ball Simple — Black Ebonite Gag (Large Ball) (Simple) `Devious Devices - Expansion.esm:0x47c05`
    - Pony — Black Ebonite Gag (Pony) `Devious Devices - Expansion.esm:0x3b219`
    - Pony Blinders — Black Ebonite Gag (Pony) (Blinders) `Devious Devices - Expansion.esm:0x3b225`
    - Pony Ears — Black Ebonite Gag (Pony) (Ears) `Devious Devices - Expansion.esm:0x3b221`
    - Pony Harness — Black Ebonite Gag (Pony) (Harness) `Devious Devices - Expansion.esm:0x3b229`
    - Pony Strap — Black Ebonite Gag (Pony) (Strap) `Devious Devices - Expansion.esm:0x3b21d`
    - Mask Open Eyes — Black Ebonite Mask (Open Eyes) `Devious Devices - Expansion.esm:0x3d855`
    - Mask Open Face — Black Ebonite Mask (Open Face) `Devious Devices - Expansion.esm:0x3d857`
    - Muzzle Lips — Black Ebonite Muzzle Lips Gag `Devious Devices - Expansion.esm:0x586c7`
  - **pink** (1)
    - Muzzle Lips — Pink Ebonite Muzzle Lips Gag `Devious Devices - Expansion.esm:0x586c6`
  - **red** (11)
    - Face Mask — Red Ebonite Face Mask `Devious Devices - Expansion.esm:0x58505`
    - Large Ball Harness — Red Ebonite Gag (Large Ball) (Harness) `Devious Devices - Expansion.esm:0x1d9a`
    - Large Ball Simple — Red Ebonite Gag (Large Ball) (Simple) `Devious Devices - Expansion.esm:0x1d98`
    - Pony — Red Ebonite Gag (Pony) `Devious Devices - Expansion.esm:0x3bcf7`
    - Pony Blinders — Red Ebonite Gag (Pony) (Blinders) `Devious Devices - Expansion.esm:0x3bd0f`
    - Pony Ears — Red Ebonite Gag (Pony) (Ears) `Devious Devices - Expansion.esm:0x3bd07`
    - Pony Harness — Red Ebonite Gag (Pony) (Harness) `Devious Devices - Expansion.esm:0x3bd17`
    - Pony Strap — Red Ebonite Gag (Pony) (Strap) `Devious Devices - Expansion.esm:0x3bcff`
    - Mask Open Eyes — Red Ebonite Mask (Open Eyes) `Devious Devices - Expansion.esm:0x12d5`
    - Mask Open Face — Red Ebonite Mask (Open Face) `Devious Devices - Expansion.esm:0x1844`
    - Muzzle Lips — Red Ebonite Muzzle Lips Gag `Devious Devices - Expansion.esm:0x586c5`
  - **white** (11)
    - Face Mask — White Ebonite Face Mask `Devious Devices - Expansion.esm:0x2313`
    - Large Ball Harness — White Ebonite Gag (Large Ball) (Harness) `Devious Devices - Expansion.esm:0x1dac`
    - Large Ball Simple — White Ebonite Gag (Large Ball) (Simple) `Devious Devices - Expansion.esm:0x1dae`
    - Pony — White Ebonite Gag (Pony) `Devious Devices - Expansion.esm:0x3bcfb`
    - Pony Blinders — White Ebonite Gag (Pony) (Blinders) `Devious Devices - Expansion.esm:0x3bd13`
    - Pony Ears — White Ebonite Gag (Pony) (Ears) `Devious Devices - Expansion.esm:0x3bd0b`
    - Pony Harness — White Ebonite Gag (Pony) (Harness) `Devious Devices - Expansion.esm:0x3bd1b`
    - Pony Strap — White Ebonite Gag (Pony) (Strap) `Devious Devices - Expansion.esm:0x3bd03`
    - Mask Open Eyes — White Ebonite Mask (Open Eyes) `Devious Devices - Expansion.esm:0x183c`
    - Mask Open Face — White Ebonite Mask (Open Face) `Devious Devices - Expansion.esm:0x58508`
    - Muzzle Lips — White Ebonite Muzzle Lips Gag `Devious Devices - Expansion.esm:0x586c4`
- **iron** (14)
  - Bit — Iron Gag (Bit) `Devious Devices - Expansion.esm:0x1f6c9`
  - Choke Pear — Iron Gag (Choke Pear) `Devious Devices - Expansion.esm:0x1c62c`
  - Ring — Iron Gag (Ring) `Devious Devices - Expansion.esm:0x1f6c7`
  - Wood Bit — Iron Gag (Wood Bit) `Devious Devices - Expansion.esm:0x1f6cb`
  - Iron Scold's Bridle `Devious Devices - Expansion.esm:0x1b072`
  - Scold's Bridle Heavy — Iron Scold's Bridle (Heavy) `Devious Devices - Expansion.esm:0x1b074`
  - Iron Scold's Bridle (Light) `Devious Devices - Expansion.esm:0x1ab0e`
  - Rusty Bit — Rusty Iron Gag (Bit) `Devious Devices - Expansion.esm:0x1fc37`
  - Rusty Choke Pear — Rusty Iron Gag (Choke Pear) `Devious Devices - Expansion.esm:0x1fc57`
  - Rusty Ring — Rusty Iron Gag (Ring) `Devious Devices - Expansion.esm:0x1fc3f`
  - Rusty Wood Bit — Rusty Iron Gag (Wood Bit) `Devious Devices - Expansion.esm:0x1fc39`
  - Rusty Iron Scold's Bridle `Devious Devices - Expansion.esm:0x1b077`
  - Rusty Scold's Bridle Heavy — Rusty Iron Scold's Bridle (Heavy) `Devious Devices - Expansion.esm:0x1b079`
  - Rusty Iron Scold's Bridle (Light) `Devious Devices - Expansion.esm:0x1b076`
- **leather** (29)
  - **black** (9)
    - Large Ball Harness — Black Leather Gag (Large Ball) (Harness) `Devious Devices - Expansion.esm:0x1da4`
    - Large Ball Simple — Black Leather Gag (Large Ball) (Simple) `Devious Devices - Expansion.esm:0x1da6`
    - Pony — Black Leather Gag (Pony) `Devious Devices - Expansion.esm:0x3b21b`
    - Pony Blinders — Black Leather Gag (Pony) (Blinders) `Devious Devices - Expansion.esm:0x3b227`
    - Pony Ears — Black Leather Gag (Pony) (Ears) `Devious Devices - Expansion.esm:0x3b223`
    - Pony Harness — Black Leather Gag (Pony) (Harness) `Devious Devices - Expansion.esm:0x3b22b`
    - Pony Strap — Black Leather Gag (Pony) (Strap) `Devious Devices - Expansion.esm:0x3b21f`
    - Muzzle Lips — Black Leather Muzzle Lips Gag `Devious Devices - Expansion.esm:0xd74`
    - Heavy Penis — Heavy Leather Penis Gag (Black) `Devious Devices - Expansion.esm:0xa100ec`
  - **pink** (1)
    - Muzzle Lips — Pink Leather Muzzle Lips Gag `Devious Devices - Expansion.esm:0x586c3`
  - **red** (9)
    - Heavy Penis — Heavy Leather Penis Gag (Red) `Devious Devices - Expansion.esm:0xa100ee`
    - Large Ball Harness — Red Leather Gag (Large Ball) (Harness) `Devious Devices - Expansion.esm:0x1da8`
    - Large Ball Simple — Red Leather Gag (Large Ball) (Simple) `Devious Devices - Expansion.esm:0x1daa`
    - Pony — Red Leather Gag (Pony) `Devious Devices - Expansion.esm:0x3bcf9`
    - Pony Blinders — Red Leather Gag (Pony) (Blinders) `Devious Devices - Expansion.esm:0x3bd11`
    - Pony Ears — Red Leather Gag (Pony) (Ears) `Devious Devices - Expansion.esm:0x3bd09`
    - Pony Harness — Red Leather Gag (Pony) (Harness) `Devious Devices - Expansion.esm:0x3bd19`
    - Pony Strap — Red Leather Gag (Pony) (Strap) `Devious Devices - Expansion.esm:0x3bd01`
    - Muzzle Lips — Red Leather Muzzle Lips Gag `Devious Devices - Expansion.esm:0x586c2`
  - **white** (9)
    - Heavy Penis — Heavy Leather Penis Gag (White) `Devious Devices - Expansion.esm:0xa100f0`
    - Large Ball Harness — White Leather Gag (Large Ball) (Harness) `Devious Devices - Expansion.esm:0x1db0`
    - Large Ball Simple — White Leather Gag (Large Ball) (Simple) `Devious Devices - Expansion.esm:0x1db2`
    - Pony — White Leather Gag (Pony) `Devious Devices - Expansion.esm:0x3bcfd`
    - Pony Blinders — White Leather Gag (Pony) (Blinders) `Devious Devices - Expansion.esm:0x3bd15`
    - Pony Ears — White Leather Gag (Pony) (Ears) `Devious Devices - Expansion.esm:0x3bd0d`
    - Pony Harness — White Leather Gag (Pony) (Harness) `Devious Devices - Expansion.esm:0x3bd1d`
    - Pony Strap — White Leather Gag (Pony) (Strap) `Devious Devices - Expansion.esm:0x3bd05`
    - Muzzle Lips — White Leather Muzzle Lips Gag `Devious Devices - Expansion.esm:0x586c1`
  - **other** (1)
    - Heavy Penis — Heavy Leather Penis Gag `Devious Devices - Expansion.esm:0xa100db`
- **rope** (8)
  - Black Rope Ball Gag `Devious Devices - Expansion.esm:0x1dc7`
  - Black Rope Bit Gag `Devious Devices - Expansion.esm:0x1dcd`
  - Red Rope Ball Gag `Devious Devices - Expansion.esm:0x1dc9`
  - Red Rope Bit Gag `Devious Devices - Expansion.esm:0x1dcf`
  - Rope Ball Gag `Devious Devices - Expansion.esm:0x486d0`
  - Rope Bit Gag `Devious Devices - Expansion.esm:0x486d3`
  - White Rope Ball Gag `Devious Devices - Expansion.esm:0x1dcb`
  - White Rope Bit Gag `Devious Devices - Expansion.esm:0x592b4`
- **other** (12)
  - Extreme Ball Gag Harness (Black) `Devious Devices - Expansion.esm:0x4fe93`
  - Extreme Ball Gag Harness (Purple) `Devious Devices - Expansion.esm:0x4f925`
  - Extreme Ball Gag Harness (Red) `Devious Devices - Expansion.esm:0x4f927`
  - Extreme Inflatable Harness — Extreme Inflatable Gag Harness `Devious Devices - Expansion.esm:0x4f92b`
  - Extreme Panel Harness — Extreme Panel Gag Harness `Devious Devices - Expansion.esm:0x4f92c`
  - Inflatable Panel — Inflatable Panel Gag `Devious Devices - Expansion.esm:0x56785`
  - Tape Gag `Devious Devices - Expansion.esm:0x4b7b5`
  - Tape Gag `Devious Devices - Expansion.esm:0x4b7b7`
  - Tape Gag `Devious Devices - Expansion.esm:0x4b7b9`
  - Face Mask — Transparent Face Mask `Devious Devices - Expansion.esm:0x49c82`
  - Mask Open Eyes — Transparent Mask (Open Eyes) `Devious Devices - Expansion.esm:0x49c76`
  - Mask Open Face — Transparent Mask (Open Face) `Devious Devices - Expansion.esm:0x49c79`

## Hood

- **ebonite** (63)
  - **black** (5)
    - Gas Mask — Black Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d2ce`
    - Gas Mask filter — Black Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da19`
    - Gas Mask rebreather — Black Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da37`
    - Gas Mask tube — Black Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9fb`
    - Mask Open — Black Ebonite Mask (Open) `Devious Devices - Expansion.esm:0x3d859`
  - **blue** (4)
    - Gas Mask — Blue Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9c3`
    - Gas Mask filter — Blue Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3d9fd`
    - Gas Mask rebreather — Blue Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da1b`
    - Gas Mask tube — Blue Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9df`
  - **green** (8)
    - Dark Gas Mask — Dark Green Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9c7`
    - Dark Gas Mask filter — Dark Green Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da01`
    - Dark Gas Mask rebreather — Dark Green Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da1f`
    - Dark Gas Mask tube — Dark Green Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9e3`
    - Gas Mask — Green Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9cf`
    - Gas Mask filter — Green Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da09`
    - Gas Mask rebreather — Green Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da27`
    - Gas Mask tube — Green Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9eb`
  - **grey** (8)
    - Dark Gas Mask — Dark Grey Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9c9`
    - Dark Gas Mask filter — Dark Grey Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da03`
    - Dark Gas Mask rebreather — Dark Grey Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da21`
    - Dark Gas Mask tube — Dark Grey Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9e5`
    - Light Gas Mask — Light Grey Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9d1`
    - Light Gas Mask filter — Light Grey Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da0b`
    - Light Gas Mask rebreather — Light Grey Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da29`
    - Light Gas Mask tube — Light Grey Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9ed`
  - **orange** (4)
    - Gas Mask — Orange Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9d3`
    - Gas Mask filter — Orange Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da0d`
    - Gas Mask rebreather — Orange Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da2b`
    - Gas Mask tube — Orange Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9ef`
  - **pink** (4)
    - Gas Mask — Pink Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9d5`
    - Gas Mask filter — Pink Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da0f`
    - Gas Mask rebreather — Pink Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da2d`
    - Gas Mask tube — Pink Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9f1`
  - **purple** (4)
    - Gas Mask — Purple Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9d7`
    - Gas Mask filter — Purple Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da11`
    - Gas Mask rebreather — Purple Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da2f`
    - Gas Mask tube — Purple Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9f3`
  - **red** (9)
    - Dark Gas Mask — Dark Red Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9cb`
    - Dark Gas Mask filter — Dark Red Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da05`
    - Dark Gas Mask rebreather — Dark Red Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da23`
    - Dark Gas Mask tube — Dark Red Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9e7`
    - Gas Mask — Red Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9d9`
    - Gas Mask filter — Red Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da13`
    - Gas Mask rebreather — Red Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da31`
    - Gas Mask tube — Red Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9f5`
    - Mask Open — Red Ebonite Mask (Open) `Devious Devices - Expansion.esm:0x1843`
  - **white** (5)
    - Gas Mask — White Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9db`
    - Gas Mask filter — White Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da15`
    - Gas Mask rebreather — White Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da33`
    - Gas Mask tube — White Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9f7`
    - Mask Open — White Ebonite Mask (Open) `Devious Devices - Expansion.esm:0x5850a`
  - **yellow** (4)
    - Gas Mask — Yellow Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9dd`
    - Gas Mask filter — Yellow Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da17`
    - Gas Mask rebreather — Yellow Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da35`
    - Gas Mask tube — Yellow Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9f9`
  - **other** (8)
    - Cyan Gas Mask — Cyan Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9c5`
    - Cyan Gas Mask filter — Cyan Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3d9ff`
    - Cyan Gas Mask rebreather — Cyan Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da1d`
    - Cyan Gas Mask tube — Cyan Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9e1`
    - Golden Gas Mask — Golden Ebonite Gas Mask `Devious Devices - Expansion.esm:0x3d9cd`
    - Golden Gas Mask filter — Golden Ebonite Gas Mask (filter) `Devious Devices - Expansion.esm:0x3da07`
    - Golden Gas Mask rebreather — Golden Ebonite Gas Mask (rebreather) `Devious Devices - Expansion.esm:0x3da25`
    - Golden Gas Mask tube — Golden Ebonite Gas Mask (tube) `Devious Devices - Expansion.esm:0x3d9e9`
- **other** (2)
  - Mask of Shame `Devious Devices - Expansion.esm:0x1e69b`
  - Mask Open — Transparent Mask (Open) `Devious Devices - Expansion.esm:0x49c7c`

## Collar

- **chain** (1)
  - Chain Collar `Devious Devices - Expansion.esm:0x4f90e`
- **ebonite** (24)
  - **black** (4)
    - Catsuit — Black Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d2ca`
    - Simple — Black Ebonite Collar (Simple) `Devious Devices - Expansion.esm:0x4e30a`
    - Spiked — Black Ebonite Collar (Spiked) `Devious Devices - Expansion.esm:0x4e316`
    - Studded — Black Ebonite Collar (Studded) `Devious Devices - Expansion.esm:0x4e310`
  - **blue** (1)
    - Catsuit — Blue Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d94e`
  - **green** (2)
    - Dark Catsuit — Dark Green Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d952`
    - Catsuit — Green Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d95a`
  - **grey** (2)
    - Dark Catsuit — Dark Grey Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d954`
    - Light Catsuit — Light Grey Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d95c`
  - **orange** (1)
    - Catsuit — Orange Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d95e`
  - **pink** (1)
    - Catsuit — Pink Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d960`
  - **purple** (1)
    - Catsuit — Purple Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d962`
  - **red** (5)
    - Dark Catsuit — Dark Red Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d956`
    - Catsuit — Red Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d964`
    - Simple — Red Ebonite Collar (Simple) `Devious Devices - Expansion.esm:0x4e30c`
    - Spiked — Red Ebonite Collar (Spiked) `Devious Devices - Expansion.esm:0x4e318`
    - Studded — Red Ebonite Collar (Studded) `Devious Devices - Expansion.esm:0x4e312`
  - **white** (4)
    - Catsuit — White Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d966`
    - Simple — White Ebonite Collar (Simple) `Devious Devices - Expansion.esm:0x4e30e`
    - Spiked — White Ebonite Collar (Spiked) `Devious Devices - Expansion.esm:0x4e31a`
    - Studded — White Ebonite Collar (Studded) `Devious Devices - Expansion.esm:0x4e314`
  - **yellow** (1)
    - Catsuit — Yellow Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d968`
  - **other** (2)
    - Cyan Catsuit — Cyan Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d950`
    - Golden Catsuit — Golden Ebonite Catsuit Collar `Devious Devices - Expansion.esm:0x3d958`
- **iron** (18)
  - Chain Harness — Iron Chain Harness `Devious Devices - Expansion.esm:0x1c0c6`
  - Chain Harness Body — Iron Chain Harness (Body) `Devious Devices - Expansion.esm:0x1c0b7`
  - Iron Collar `Devious Devices - Expansion.esm:0x1e687`
  - Lengthy Chain — Iron Collar (Lengthy Chain) `Devious Devices - Expansion.esm:0x2e4de`
  - Long Chain — Iron Collar (Long Chain) `Devious Devices - Expansion.esm:0x2e4df`
  - Medium Chain — Iron Collar (Medium Chain) `Devious Devices - Expansion.esm:0x2e4dd`
  - Nipple Chain — Iron Collar (Nipple Chain) `Devious Devices - Expansion.esm:0x1e685`
  - Short Chain — Iron Collar (Short Chain) `Devious Devices - Expansion.esm:0x2e4dc`
  - Prisoner Chains — Iron Prisoner Chains `Devious Devices - Expansion.esm:0x2fa8b`
  - Rusty Chain Harness — Rusty Iron Chain Harness `Devious Devices - Expansion.esm:0x1e698`
  - Rusty Chain Harness Body — Rusty Iron Chain Harness (Body) `Devious Devices - Expansion.esm:0x1e68d`
  - Rusty — Rusty Iron Collar `Devious Devices - Expansion.esm:0x1e688`
  - Rusty Lengthy Chain — Rusty Iron Collar (Lengthy Chain) `Devious Devices - Expansion.esm:0x2e4e2`
  - Rusty Long Chain — Rusty Iron Collar (Long Chain) `Devious Devices - Expansion.esm:0x2e4e3`
  - Rusty Medium Chain — Rusty Iron Collar (Medium Chain) `Devious Devices - Expansion.esm:0x2e4e1`
  - Rusty Nipple Chain — Rusty Iron Collar (Nipple Chain) `Devious Devices - Expansion.esm:0x1fc41`
  - Rusty Short Chain — Rusty Iron Collar (Short Chain) `Devious Devices - Expansion.esm:0x2e4e0`
  - Rusty Prisoner Chains — Rusty Iron Prisoner Chains `Devious Devices - Expansion.esm:0x2fa8f`
- **leather** (4)
  - Heavy Leather Collar `Devious Devices - Expansion.esm:0xa100d8`
  - Heavy Leather Collar (Black) `Devious Devices - Expansion.esm:0xa100e2`
  - Heavy Leather Collar (Red) `Devious Devices - Expansion.esm:0xa100e4`
  - Heavy Leather Collar (White) `Devious Devices - Expansion.esm:0xa100e6`
- **padded** (16)
  - Black Collar (Padded) `Devious Devices - Expansion.esm:0x58474`
  - Black Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x58468`
  - Black Lustrous Collar (Padded) `Devious Devices - Expansion.esm:0x1856`
  - Black Lustrous Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x58620`
  - Golden — Golden Collar (Padded) `Devious Devices - Expansion.esm:0x4000f`
  - Golden Posture — Golden Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x40005`
  - Red Collar (Padded) `Devious Devices - Expansion.esm:0x58470`
  - Red Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x58464`
  - Red Lustrous Collar (Padded) `Devious Devices - Expansion.esm:0x1858`
  - Red Lustrous Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x1846`
  - Silver Collar (Padded) `Devious Devices - Expansion.esm:0x40012`
  - Silver Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x40006`
  - White Collar (Padded) `Devious Devices - Expansion.esm:0x58472`
  - White Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x58466`
  - White Lustrous Collar (Padded) `Devious Devices - Expansion.esm:0x185a`
  - White Lustrous Collar (Padded) (Posture) `Devious Devices - Expansion.esm:0x1848`
- **rope** (8)
  - Black Rope Collar `Devious Devices - Expansion.esm:0x1dc1`
  - Black Rope Collar `Devious Devices - Expansion.esm:0x592ba`
  - Red Rope Collar `Devious Devices - Expansion.esm:0x1dc3`
  - Red Rope Collar `Devious Devices - Expansion.esm:0x592b9`
  - Rope Collar `Devious Devices - Expansion.esm:0x486d7`
  - Rope Collar `Devious Devices - Expansion.esm:0x486da`
  - White Rope Collar `Devious Devices - Expansion.esm:0x1dc5`
  - White Rope Collar `Devious Devices - Expansion.esm:0x592b8`
- **other** (8)
  - Bell — Bell Collar `Devious Devices - Expansion.esm:0x4f910`
  - Elbow Shackles with — Elbow Shackles with Collar `Devious Devices - Expansion.esm:0x530c1`
  - Hooked Elbow Shackles `Devious Devices - Expansion.esm:0x53625`
  - Kitten — Kitten Collar `Devious Devices - Expansion.esm:0x4f912`
  - Pet — Pet Collar `Devious Devices - Expansion.esm:0x4f914`
  - Pony — Pony Collar `Devious Devices - Integration.esm:0x866ba`
  - Puppy — Puppy Collar `Devious Devices - Expansion.esm:0x4f916`
  - Restrictive — Transparent Restrictive Collar `Devious Devices - Expansion.esm:0x47bfa`

## Piercing Nipple

- Chain Harness Chain — Iron Chain Harness (Nipple Chain) `Devious Devices - Expansion.esm:0x1c0c4`
- Clamps Nipples — Iron Clamps (Nipples) `Devious Devices - Expansion.esm:0x1c62a`
- Piercings Nipples — Iron Piercings (Nipples) `Devious Devices - Expansion.esm:0x1cb91`
- Rusty Chain Harness Chain — Rusty Iron Chain Harness (Nipple Chain) `Devious Devices - Expansion.esm:0x1e696`
- Rusty Clamps Nipples — Rusty Iron Clamps (Nipples) `Devious Devices - Expansion.esm:0x1fc53`
- Rusty Piercings Nipples — Rusty Iron Piercings (Nipples) `Devious Devices - Expansion.esm:0x1fc55`

## Body

- **iron** (2)
  - Chain Harness Bra — Iron Chain Harness (Bra) `Devious Devices - Expansion.esm:0x1c0be`
  - Rusty Chain Harness Bra — Rusty Iron Chain Harness (Bra) `Devious Devices - Expansion.esm:0x1e690`
- **padded** (8)
  - Black Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x58462`
  - Black Lustrous Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x58626`
  - Golden Chastity Bra — Golden Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x3ffff`
  - Red Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x58458`
  - Red Lustrous Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x12d8`
  - Silver Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x40002`
  - White Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x58460`
  - White Lustrous Chastity Bra (Padded) `Devious Devices - Expansion.esm:0x12da`
- **rope** (128)
  - **black** (32)
    - **chaotic** (6)
      - Chaotic Pentagram Corset Exp — Black Chaotic Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fc7`
      - Chaotic Corset — Black Chaotic Rope Corset `Devious Devices - Expansion.esm:0x51fbe`
      - Chaotic Corset Exp — Black Chaotic Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fc6`
      - Chaotic Harness — Black Chaotic Rope Harness `Devious Devices - Expansion.esm:0x51fba`
      - Chaotic Simple Corset Exp — Black Chaotic Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fc8`
      - Chaotic Top Corset Exp — Black Chaotic Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fc9`
    - **corset** (2)
      - Corset — Black Rope Corset `Devious Devices - Expansion.esm:0x51fc2`
      - Corset Exp — Black Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fca`
    - **extreme** (1)
      - Extreme Harness — Black Extreme Rope Harness `Devious Devices - Expansion.esm:0x51fce`
    - **full** (2)
      - Full Top Chaotic Harness — Black Full Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x51fb8`
      - Full Top Harness — Black Full Top Rope Harness `Devious Devices - Expansion.esm:0x51fcf`
    - **harness** (1)
      - Harness — Black Rope Harness `Devious Devices - Expansion.esm:0x592aa`
    - **hishi** (2)
      - Hishi Chaotic Harness — Black Hishi Chaotic Rope Harness `Devious Devices - Expansion.esm:0x51fb9`
      - Hishi Karada Harness — Black Hishi Karada Rope Harness `Devious Devices - Expansion.esm:0x51fd0`
    - **pentagram** (6)
      - Pentagram Chaotic Corset — Black Pentagram Chaotic Rope Corset `Devious Devices - Expansion.esm:0x51fbf`
      - Pentagram Chaotic Harness — Black Pentagram Chaotic Rope Harness `Devious Devices - Expansion.esm:0x51fbb`
      - Pentagram Crotch Harness — Black Pentagram Crotch Rope Harness `Devious Devices - Expansion.esm:0x51fd1`
      - Pentagram Corset — Black Pentagram Rope Corset `Devious Devices - Expansion.esm:0x51fc3`
      - Pentagram Corset Exp — Black Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fcb`
      - Pentagram Harness — Black Pentagram Rope Harness `Devious Devices - Expansion.esm:0x51fd2`
    - **simple** (6)
      - Simple Chaotic Corset — Black Simple Chaotic Rope Corset `Devious Devices - Expansion.esm:0x51fc0`
      - Simple Chaotic Harness — Black Simple Chaotic Rope Harness `Devious Devices - Expansion.esm:0x51fbc`
      - Simple Crotch Harness — Black Simple Crotch Rope Harness `Devious Devices - Expansion.esm:0x51fd3`
      - Simple Corset — Black Simple Rope Corset `Devious Devices - Expansion.esm:0x51fc4`
      - Simple Corset Exp — Black Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fcc`
      - Simple Harness — Black Simple Rope Harness `Devious Devices - Expansion.esm:0x51fd4`
    - **top** (6)
      - Top Chaotic Corset — Black Top Chaotic Rope Corset `Devious Devices - Expansion.esm:0x51fc1`
      - Top Chaotic Harness — Black Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x51fbd`
      - Top Crotch Harness — Black Top Crotch Rope Harness `Devious Devices - Expansion.esm:0x51fd5`
      - Top Corset — Black Top Rope Corset `Devious Devices - Expansion.esm:0x51fc5`
      - Top Corset Exp — Black Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x51fcd`
      - Top Harness — Black Top Rope Harness `Devious Devices - Expansion.esm:0x51fd6`
  - **red** (32)
    - **chaotic** (6)
      - Chaotic Pentagram Corset Exp — Red Chaotic Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509e7`
      - Chaotic Corset — Red Chaotic Rope Corset `Devious Devices - Expansion.esm:0x509d6`
      - Chaotic Corset Exp — Red Chaotic Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509e6`
      - Chaotic Harness — Red Chaotic Rope Harness `Devious Devices - Expansion.esm:0x509ce`
      - Chaotic Simple Corset Exp — Red Chaotic Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509ea`
      - Chaotic Top Corset Exp — Red Chaotic Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509ec`
    - **corset** (2)
      - Corset — Red Rope Corset `Devious Devices - Expansion.esm:0x509de`
      - Corset Exp — Red Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509ee`
    - **extreme** (1)
      - Extreme Harness — Red Extreme Rope Harness `Devious Devices - Expansion.esm:0x509f6`
    - **full** (2)
      - Full Top Chaotic Harness — Red Full Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x509ca`
      - Full Top Harness — Red Full Top Rope Harness `Devious Devices - Expansion.esm:0x509f8`
    - **harness** (1)
      - Harness — Red Rope Harness `Devious Devices - Expansion.esm:0x592a8`
    - **hishi** (2)
      - Hishi Chaotic Harness — Red Hishi Chaotic Rope Harness `Devious Devices - Expansion.esm:0x509cc`
      - Hishi Karada Harness — Red Hishi Karada Rope Harness `Devious Devices - Expansion.esm:0x509fa`
    - **pentagram** (6)
      - Pentagram Chaotic Corset — Red Pentagram Chaotic Rope Corset `Devious Devices - Expansion.esm:0x509d7`
      - Pentagram Chaotic Harness — Red Pentagram Chaotic Rope Harness `Devious Devices - Expansion.esm:0x509cf`
      - Pentagram Crotch Harness — Red Pentagram Crotch Rope Harness `Devious Devices - Expansion.esm:0x509fc`
      - Pentagram Corset — Red Pentagram Rope Corset `Devious Devices - Expansion.esm:0x509df`
      - Pentagram Corset Exp — Red Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509ef`
      - Pentagram Harness — Red Pentagram Rope Harness `Devious Devices - Expansion.esm:0x509fe`
    - **simple** (6)
      - Simple Chaotic Corset — Red Simple Chaotic Rope Corset `Devious Devices - Expansion.esm:0x509db`
      - Simple Chaotic Harness — Red Simple Chaotic Rope Harness `Devious Devices - Expansion.esm:0x509d2`
      - Simple Crotch Harness — Red Simple Crotch Rope Harness `Devious Devices - Expansion.esm:0x50a00`
      - Simple Corset — Red Simple Rope Corset `Devious Devices - Expansion.esm:0x509e2`
      - Simple Corset Exp — Red Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509f2`
      - Simple Harness — Red Simple Rope Harness `Devious Devices - Expansion.esm:0x50a02`
    - **top** (6)
      - Top Chaotic Corset — Red Top Chaotic Rope Corset `Devious Devices - Expansion.esm:0x509dc`
      - Top Chaotic Harness — Red Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x509d4`
      - Top Crotch Harness — Red Top Crotch Rope Harness `Devious Devices - Expansion.esm:0x50a04`
      - Top Corset — Red Top Rope Corset `Devious Devices - Expansion.esm:0x509e5`
      - Top Corset Exp — Red Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x509f4`
      - Top Harness — Red Top Rope Harness `Devious Devices - Expansion.esm:0x50a06`
  - **white** (32)
    - **chaotic** (6)
      - Chaotic Pentagram Corset Exp — White Chaotic Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x5256d`
      - Chaotic Corset — White Chaotic Rope Corset `Devious Devices - Expansion.esm:0x52564`
      - Chaotic Corset Exp — White Chaotic Rope Corset (Exp) `Devious Devices - Expansion.esm:0x5256c`
      - Chaotic Harness — White Chaotic Rope Harness `Devious Devices - Expansion.esm:0x52560`
      - Chaotic Simple Corset Exp — White Chaotic Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x5256e`
      - Chaotic Top Corset Exp — White Chaotic Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x5256f`
    - **corset** (2)
      - Corset — White Rope Corset `Devious Devices - Expansion.esm:0x52568`
      - Corset Exp — White Rope Corset (Exp) `Devious Devices - Expansion.esm:0x52570`
    - **extreme** (1)
      - Extreme Harness — White Extreme Rope Harness `Devious Devices - Expansion.esm:0x52574`
    - **full** (2)
      - Full Top Chaotic Harness — White Full Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x5255e`
      - Full Top Harness — White Full Top Rope Harness `Devious Devices - Expansion.esm:0x52575`
    - **harness** (1)
      - Harness — White Rope Harness `Devious Devices - Expansion.esm:0x592a6`
    - **hishi** (2)
      - Hishi Chaotic Harness — White Hishi Chaotic Rope Harness `Devious Devices - Expansion.esm:0x5255f`
      - Hishi Karada Harness — White Hishi Karada Rope Harness `Devious Devices - Expansion.esm:0x52576`
    - **pentagram** (6)
      - Pentagram Chaotic Corset — White Pentagram Chaotic Rope Corset `Devious Devices - Expansion.esm:0x52565`
      - Pentagram Chaotic Harness — White Pentagram Chaotic Rope Harness `Devious Devices - Expansion.esm:0x52561`
      - Pentagram Crotch Harness — White Pentagram Crotch Rope Harness `Devious Devices - Expansion.esm:0x52577`
      - Pentagram Corset — White Pentagram Rope Corset `Devious Devices - Expansion.esm:0x52569`
      - Pentagram Corset Exp — White Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x52571`
      - Pentagram Harness — White Pentagram Rope Harness `Devious Devices - Expansion.esm:0x52578`
    - **simple** (6)
      - Simple Chaotic Corset — White Simple Chaotic Rope Corset `Devious Devices - Expansion.esm:0x52566`
      - Simple Chaotic Harness — White Simple Chaotic Rope Harness `Devious Devices - Expansion.esm:0x52562`
      - Simple Crotch Harness — White Simple Crotch Rope Harness `Devious Devices - Expansion.esm:0x52579`
      - Simple Corset — White Simple Rope Corset `Devious Devices - Expansion.esm:0x5256a`
      - Simple Corset Exp — White Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x52572`
      - Simple Harness — White Simple Rope Harness `Devious Devices - Expansion.esm:0x5257a`
    - **top** (6)
      - Top Chaotic Corset — White Top Chaotic Rope Corset `Devious Devices - Expansion.esm:0x52567`
      - Top Chaotic Harness — White Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x52563`
      - Top Crotch Harness — White Top Crotch Rope Harness `Devious Devices - Expansion.esm:0x5257b`
      - Top Corset — White Top Rope Corset `Devious Devices - Expansion.esm:0x5256b`
      - Top Corset Exp — White Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x52573`
      - Top Harness — White Top Rope Harness `Devious Devices - Expansion.esm:0x5257c`
  - **other** (32)
    - **chaotic** (6)
      - Chaotic Pentagram Corset Exp — Chaotic Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee23`
      - Chaotic Corset — Chaotic Rope Corset `Devious Devices - Expansion.esm:0x4e8b8`
      - Chaotic Corset Exp — Chaotic Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee29`
      - Chaotic Harness — Chaotic Rope Harness `Devious Devices - Expansion.esm:0x4e8af`
      - Chaotic Simple Corset Exp — Chaotic Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee25`
      - Chaotic Top Corset Exp — Chaotic Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee27`
    - **corset** (2)
      - Corset — Rope Corset `Devious Devices - Expansion.esm:0x4e8c0`
      - Corset Exp — Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee31`
    - **extreme** (1)
      - Extreme Harness — Extreme Rope Harness `Devious Devices - Expansion.esm:0x4ee33`
    - **full** (2)
      - Full Top Chaotic Harness — Full Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x4e8a6`
      - Full Top Harness — Full Top Rope Harness `Devious Devices - Expansion.esm:0x4ee35`
    - **harness** (1)
      - Harness — Rope Harness `Devious Devices - Expansion.esm:0x592ac`
    - **hishi** (2)
      - Hishi Chaotic Harness — Hishi Chaotic Rope Harness `Devious Devices - Expansion.esm:0x4e8a7`
      - Hishi Karada Harness — Hishi Karada Rope Harness `Devious Devices - Expansion.esm:0x4ee37`
    - **pentagram** (6)
      - Pentagram Chaotic Corset — Pentagram Chaotic Rope Corset `Devious Devices - Expansion.esm:0x4e8b1`
      - Pentagram Chaotic Harness — Pentagram Chaotic Rope Harness `Devious Devices - Expansion.esm:0x4e8a9`
      - Pentagram Crotch Harness — Pentagram Crotch Rope Harness `Devious Devices - Expansion.esm:0x4ee39`
      - Pentagram Corset — Pentagram Rope Corset `Devious Devices - Expansion.esm:0x4e8b9`
      - Pentagram Corset Exp — Pentagram Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee2b`
      - Pentagram Harness — Pentagram Rope Harness `Devious Devices - Expansion.esm:0x4ee3b`
    - **simple** (6)
      - Simple Chaotic Corset — Simple Chaotic Rope Corset `Devious Devices - Expansion.esm:0x4e8b3`
      - Simple Chaotic Harness — Simple Chaotic Rope Harness `Devious Devices - Expansion.esm:0x4e8ab`
      - Simple Crotch Harness — Simple Crotch Rope Harness `Devious Devices - Expansion.esm:0x4ee3d`
      - Simple Corset — Simple Rope Corset `Devious Devices - Expansion.esm:0x4e8bb`
      - Simple Corset Exp — Simple Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee2d`
      - Simple Harness — Simple Rope Harness `Devious Devices - Expansion.esm:0x4ee3f`
    - **top** (6)
      - Top Chaotic Corset — Top Chaotic Rope Corset `Devious Devices - Expansion.esm:0x4e8b5`
      - Top Chaotic Harness — Top Chaotic Rope Harness `Devious Devices - Expansion.esm:0x4e8ad`
      - Top Crotch Harness — Top Crotch Rope Harness `Devious Devices - Expansion.esm:0x4ee41`
      - Top Corset — Top Rope Corset `Devious Devices - Expansion.esm:0x4e8bd`
      - Top Corset Exp — Top Rope Corset (Exp) `Devious Devices - Expansion.esm:0x4ee2f`
      - Top Harness — Top Rope Harness `Devious Devices - Expansion.esm:0x4ee44`
- **other** (3)
  - Restrictive Chastity Corset — Transparent Restrictive Chastity Corset `Devious Devices - Expansion.esm:0x592e2`
  - Restrictive Chastity Corset, Open — Transparent Restrictive Chastity Corset, Open `Devious Devices - Expansion.esm:0x592e1`
  - Restrictive Corset — Transparent Restrictive Corset `Devious Devices - Expansion.esm:0x47bfe`

## Arms

- **ebonite** (40)
  - **black** (5)
    - Boxbinder Hidden — Black Ebonite Boxbinder (Hidden arms) `Devious Devices - Expansion.esm:0xa10033`
    - Catsuit Gloves — Black Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d2c6`
    - Catsuit Long Gloves — Black Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d2d1`
    - Elbowbinder — Black Ebonite Elbowbinder `Devious Devices - Expansion.esm:0x415a3`
    - Paw Bondage Mittens — Black Ebonite Paw Bondage Mittens `Devious Devices - Expansion.esm:0x26ddf`
  - **blue** (2)
    - Catsuit Gloves — Blue Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d904`
    - Catsuit Long Gloves — Blue Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d96a`
  - **green** (4)
    - Dark Catsuit Gloves — Dark Green Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d908`
    - Dark Catsuit Long Gloves — Dark Green Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d96e`
    - Catsuit Gloves — Green Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d910`
    - Catsuit Long Gloves — Green Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d978`
  - **grey** (4)
    - Dark Catsuit Gloves — Dark Grey Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d90a`
    - Dark Catsuit Long Gloves — Dark Grey Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d970`
    - Light Catsuit Gloves — Light Grey Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d912`
    - Light Catsuit Long Gloves — Light Grey Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d97a`
  - **orange** (2)
    - Catsuit Gloves — Orange Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d914`
    - Catsuit Long Gloves — Orange Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d97c`
  - **pink** (2)
    - Catsuit Gloves — Pink Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d916`
    - Catsuit Long Gloves — Pink Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d97e`
  - **purple** (2)
    - Catsuit Gloves — Purple Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d918`
    - Catsuit Long Gloves — Purple Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d980`
  - **red** (7)
    - Dark Catsuit Gloves — Dark Red Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d90c`
    - Dark Catsuit Long Gloves — Dark Red Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d974`
    - Boxbinder Hidden — Red Ebonite Boxbinder (Hidden arms) `Devious Devices - Expansion.esm:0xa10039`
    - Catsuit Gloves — Red Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d91a`
    - Catsuit Long Gloves — Red Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d982`
    - Elbowbinder — Red Ebonite Elbowbinder `Devious Devices - Expansion.esm:0x415a5`
    - Paw Bondage Mittens — Red Ebonite Paw Bondage Mittens `Devious Devices - Expansion.esm:0x26879`
  - **white** (6)
    - Red+ Catsuit Gloves — Red+White Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d91c`
    - Boxbinder Hidden — White Ebonite Boxbinder (Hidden arms) `Devious Devices - Expansion.esm:0xa1003b`
    - Catsuit Gloves — White Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d91e`
    - Catsuit Long Gloves — White Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d986`
    - Elbowbinder — White Ebonite Elbowbinder `Devious Devices - Expansion.esm:0x415a7`
    - Paw Bondage Mittens — White Ebonite Paw Bondage Mittens `Devious Devices - Expansion.esm:0x26ddd`
  - **yellow** (2)
    - Catsuit Gloves — Yellow Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d920`
    - Catsuit Long Gloves — Yellow Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d988`
  - **other** (4)
    - Cyan Catsuit Gloves — Cyan Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d906`
    - Cyan Catsuit Long Gloves — Cyan Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d96c`
    - Golden Catsuit Gloves — Golden Ebonite Catsuit Gloves `Devious Devices - Expansion.esm:0x3d90e`
    - Golden Catsuit Long Gloves — Golden Ebonite Catsuit Long Gloves `Devious Devices - Expansion.esm:0x3d976`
- **iron** (9)
  - Breast Yoke — Iron Breast Yoke `Devious Devices - Expansion.esm:0x3c7fb`
  - Chain Harness — Iron Chain Harness (Arms) `Devious Devices - Expansion.esm:0x1c0bc`
  - Chain Harness Wrists — Iron Chain Harness (Wrists) `Devious Devices - Expansion.esm:0x1c0c2`
  - Handcuffs — Iron Handcuffs `Devious Devices - Expansion.esm:0x37c17`
  - Shackles — Iron Shackles `Devious Devices - Expansion.esm:0x1f164`
  - Rusty Chain Harness — Rusty Iron Chain Harness (Arms) `Devious Devices - Expansion.esm:0x1e68a`
  - Rusty Chain Harness Wrists — Rusty Iron Chain Harness (Wrists) `Devious Devices - Expansion.esm:0x201bf`
  - Rusty Handcuffs — Rusty Iron Handcuffs `Devious Devices - Expansion.esm:0x3817d`
  - Rusty Shackles — Rusty Iron Shackles `Devious Devices - Expansion.esm:0x1fc3b`
- **leather** (6)
  - Black Leather Elbowbinder `Devious Devices - Expansion.esm:0x31019`
  - Black Leather Paw Bondage Mittens `Devious Devices - Expansion.esm:0x2324d`
  - Red Leather Elbowbinder `Devious Devices - Expansion.esm:0x415a9`
  - Red Leather Paw Bondage Mittens `Devious Devices - Expansion.esm:0x237b5`
  - White Leather Elbowbinder `Devious Devices - Expansion.esm:0x415ab`
  - White Leather Paw Bondage Mittens `Devious Devices - Expansion.esm:0x237b8`
- **padded** (8)
  - Black Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x5846e`
  - Black Lustrous Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x1862`
  - Golden Cuffs — Golden Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x4000b`
  - Red Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x5846a`
  - Red Lustrous Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x1864`
  - Silver Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x40010`
  - White Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x5846c`
  - White Lustrous Cuffs (Padded) (Arms) `Devious Devices - Expansion.esm:0x1866`
- **rope** (12)
  - Black Rope Arm Cuffs `Devious Devices - Expansion.esm:0x51fb6`
  - Black Rope Armbinder `Devious Devices - Expansion.esm:0x592cc`
  - Red Rope Arm Cuffs `Devious Devices - Expansion.esm:0x509c6`
  - Red Rope Armbinder `Devious Devices - Expansion.esm:0x592ca`
  - Rope Arm Cuffs `Devious Devices - Expansion.esm:0x4e8a1`
  - Rope Armbinder `Devious Devices - Expansion.esm:0x486e3`
  - Strict Black Rope Armbinder `Devious Devices - Expansion.esm:0x592c6`
  - Strict Red Rope Armbinder `Devious Devices - Expansion.esm:0x592c4`
  - Strict Rope Armbinder `Devious Devices - Expansion.esm:0x486dd`
  - Strict White Rope Armbinder `Devious Devices - Expansion.esm:0x592c3`
  - White Rope Arm Cuffs `Devious Devices - Expansion.esm:0x5255c`
  - White Rope Armbinder `Devious Devices - Expansion.esm:0x592c8`
- **steel** (3)
  - Manacles — Steel Manacles `Devious Devices - Expansion.esm:0x3d2e6`
  - Steel Yoke `Devious Devices - Expansion.esm:0x3d2e1`
  - Steel Yoke `Devious Devices - Expansion.esm:0x4f92d`
- **other** (5)
  - Elbow Shackles `Devious Devices - Expansion.esm:0x53629`
  - High Security Armbinder `Devious Devices - Integration.esm:0x68bde`
  - Simple Ropes — Simple Ropes (Arms) `Devious Devices - Expansion.esm:0xa100b6`
  - Catsuit Long Gloves — Transparent Catsuit Long Gloves `Devious Devices - Expansion.esm:0x49711`
  - Restrictive Gloves — Transparent Restrictive Gloves `Devious Devices - Expansion.esm:0x59224`

## Belt

- **padded** (16)
  - Black Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x5845e`
  - Black Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x584fc`
  - Black Lustrous Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x58630`
  - Black Lustrous Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x58cbf`
  - Golden Chastity — Golden Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x3fffd`
  - Golden Chastity Open — Golden Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x57371`
  - Red Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x5845a`
  - Red Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x58502`
  - Red Lustrous Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x5862e`
  - Red Lustrous Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x12c6`
  - Silver Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x40000`
  - Silver Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x57373`
  - White Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x5845c`
  - White Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x584ff`
  - White Lustrous Chastity Belt (Padded) `Devious Devices - Expansion.esm:0x5862c`
  - White Lustrous Chastity Belt (Padded) (Open) `Devious Devices - Expansion.esm:0x12c8`
- **rope** (4)
  - Black Crotch Rope `Devious Devices - Expansion.esm:0x51fb5`
  - Crotch Rope `Devious Devices - Expansion.esm:0x4e89f`
  - Red Crotch Rope `Devious Devices - Expansion.esm:0x509c4`
  - White Crotch Rope `Devious Devices - Expansion.esm:0x5255b`

## Piercing Vaginal

_No devices in the file catalog._

## Plug Vaginal

- Pear of Anguish Bell — Iron Pear of Anguish (Bell) (Vaginal) `Devious Devices - Expansion.esm:0x1bb4d`
- Pear of Anguish Chain — Iron Pear of Anguish (Chain) (Vaginal) `Devious Devices - Expansion.esm:0x1b5e8`
- Pear of Anguish — Iron Pear of Anguish (Vaginal) `Devious Devices - Expansion.esm:0x1b5e6`
- Rusty Pear of Anguish Bell — Rusty Iron Pear of Anguish (Bell) (Vaginal) `Devious Devices - Expansion.esm:0x1fc47`
- Rusty Pear of Anguish Chain — Rusty Iron Pear of Anguish (Chain) (Vaginal) `Devious Devices - Expansion.esm:0x1fc4b`
- Rusty Pear of Anguish — Rusty Iron Pear of Anguish (Vaginal) `Devious Devices - Expansion.esm:0x1fc4f`

## Plug Anal

- Pear of Anguish — Iron Pear of Anguish (Anal) `Devious Devices - Expansion.esm:0x1b5df`
- Pear of Anguish Bell — Iron Pear of Anguish (Bell) (Anal) `Devious Devices - Expansion.esm:0x1b5e5`
- Pear of Anguish Chain — Iron Pear of Anguish (Chain) (Anal) `Devious Devices - Expansion.esm:0x1b5e1`
- Pear of Anguish Sign — Iron Pear of Anguish (Sign) (Anal) `Devious Devices - Expansion.esm:0x1b5e3`
- Rusty Pear of Anguish — Rusty Iron Pear of Anguish (Anal) `Devious Devices - Expansion.esm:0x1fc4d`
- Rusty Pear of Anguish Bell — Rusty Iron Pear of Anguish (Bell) (Anal) `Devious Devices - Expansion.esm:0x1fc43`
- Rusty Pear of Anguish Chain — Rusty Iron Pear of Anguish (Chain) (Anal) `Devious Devices - Expansion.esm:0x1fc49`
- Rusty Pear of Anguish Sign — Rusty Iron Pear of Anguish (Sign) (Anal) `Devious Devices - Expansion.esm:0x1fc45`

## Legs

- **chain** (1)
  - Fetters — Silver Fetters (Chain) `Devious Devices - Expansion.esm:0x3d2eb`
- **iron** (8)
  - Chain Harness — Iron Chain Harness (Legs) `Devious Devices - Expansion.esm:0x1c0ba`
  - Fetters Ball & Chain — Iron Fetters (Ball & Chain) `Devious Devices - Expansion.esm:0x2f51e`
  - Fetters Ball & Chain Long — Iron Fetters (Ball & Chain) (Long) `Devious Devices - Expansion.esm:0x2fa83`
  - Fetters Chain — Iron Fetters (Chain) `Devious Devices - Expansion.esm:0x2f517`
  - Rusty Chain Harness — Rusty Iron Chain Harness (Legs) `Devious Devices - Expansion.esm:0x1e694`
  - Rusty Fetters Ball & Chain — Rusty Iron Fetters (Ball & Chain) `Devious Devices - Expansion.esm:0x2fa87`
  - Rusty Fetters Ball & Chain Long — Rusty Iron Fetters (Ball & Chain) (Long) `Devious Devices - Expansion.esm:0x2fa89`
  - Rusty Fetters Chain — Rusty Iron Fetters (Chain) `Devious Devices - Expansion.esm:0x2f51c`
- **padded** (8)
  - Black Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x5847a`
  - Black Lustrous Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x185c`
  - Golden Cuffs — Golden Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x4000d`
  - Red Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x58476`
  - Red Lustrous Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x185e`
  - Silver Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x40014`
  - White Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x58478`
  - White Lustrous Cuffs (Padded) (Legs) `Devious Devices - Expansion.esm:0x1860`
- **rope** (4)
  - Black Rope Leg Cuffs `Devious Devices - Expansion.esm:0x51fb7`
  - Red Rope Leg Cuffs `Devious Devices - Expansion.esm:0x509c8`
  - Rope Leg Cuffs `Devious Devices - Expansion.esm:0x4e8a3`
  - White Rope Leg Cuffs `Devious Devices - Expansion.esm:0x5255d`
- **steel** (1)
  - Fetters Chain — Black Steel Fetters (Chain) `Devious Devices - Expansion.esm:0x3d2e8`
- **other** (1)
  - Simple Ropes Leg Cuffs — Simple Ropes (Leg Cuffs) `Devious Devices - Expansion.esm:0xa100bc`

## Boots

- **ebonite** (51)
  - **black** (5)
    - Catsuit Ballet — Black Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d2d4`
    - Catsuit — Black Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57375`
    - Catsuit Socks — Black Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d2c8`
    - High Heels — Black Ebonite High Heels `Devious Devices - Expansion.esm:0x5859c`
    - Pony Play — Black Ebonite Pony Play Boots `Devious Devices - Expansion.esm:0x4a1e7`
  - **blue** (3)
    - Catsuit Ballet — Blue Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d98a`
    - Catsuit — Blue Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57376`
    - Catsuit Socks — Blue Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d922`
  - **green** (6)
    - Dark Catsuit Ballet — Dark Green Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d98e`
    - Dark Catsuit — Dark Green Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x5737b`
    - Dark Catsuit Socks — Dark Green Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d926`
    - Catsuit Ballet — Green Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d996`
    - Catsuit — Green Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57383`
    - Catsuit Socks — Green Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d92e`
  - **grey** (6)
    - Dark Catsuit Ballet — Dark Grey Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d990`
    - Dark Catsuit — Dark Grey Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x5737d`
    - Dark Catsuit Socks — Dark Grey Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d928`
    - Light Catsuit Ballet — Light Grey Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d998`
    - Light Catsuit — Light Grey Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57385`
    - Light Catsuit Socks — Light Grey Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d930`
  - **orange** (3)
    - Catsuit Ballet — Orange Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d99a`
    - Catsuit — Orange Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57387`
    - Catsuit Socks — Orange Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d932`
  - **pink** (3)
    - Catsuit Ballet — Pink Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d99c`
    - Catsuit — Pink Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57389`
    - Catsuit Socks — Pink Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d934`
  - **purple** (3)
    - Catsuit Ballet — Purple Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d99e`
    - Catsuit — Purple Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x5738b`
    - Catsuit Socks — Purple Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d936`
  - **red** (7)
    - Dark Catsuit Ballet — Dark Red Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d992`
    - Dark Catsuit — Dark Red Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x5737f`
    - Dark Catsuit Socks — Dark Red Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d92a`
    - Catsuit Ballet — Red Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d9a0`
    - Catsuit — Red Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x5738d`
    - Catsuit Socks — Red Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d938`
    - High Heels — Red Ebonite High Heels `Devious Devices - Expansion.esm:0x58596`
  - **white** (6)
    - Red+ Catsuit — Red+White Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x5738f`
    - Red+ Catsuit Socks — Red+White Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d93a`
    - Catsuit Ballet — White Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d9a2`
    - Catsuit — White Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57391`
    - Catsuit Socks — White Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d93c`
    - High Heels — White Ebonite High Heels `Devious Devices - Expansion.esm:0x58594`
  - **yellow** (3)
    - Catsuit Ballet — Yellow Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d9a4`
    - Catsuit — Yellow Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57393`
    - Catsuit Socks — Yellow Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d93e`
  - **other** (6)
    - Cyan Catsuit Ballet — Cyan Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d98c`
    - Cyan Catsuit — Cyan Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57379`
    - Cyan Catsuit Socks — Cyan Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d924`
    - Golden Catsuit Ballet — Golden Ebonite Catsuit Ballet Boots `Devious Devices - Expansion.esm:0x3d994`
    - Golden Catsuit — Golden Ebonite Catsuit Boots `Devious Devices - Expansion.esm:0x57381`
    - Golden Catsuit Socks — Golden Ebonite Catsuit Socks `Devious Devices - Expansion.esm:0x3d92c`
- **iron** (6)
  - Ballet — Iron Ballet Boots `Devious Devices - Expansion.esm:0x1f6ce`
  - Ballet Reinforced — Iron Ballet Boots (Reinforced) `Devious Devices - Expansion.esm:0x1fc31`
  - Chain Harness Ankles — Iron Chain Harness (Ankles) `Devious Devices - Expansion.esm:0x1c0c0`
  - Rusty Ballet — Rusty Iron Ballet Boots `Devious Devices - Expansion.esm:0x1fc33`
  - Rusty Ballet Reinforced — Rusty Iron Ballet Boots (Reinforced) `Devious Devices - Expansion.esm:0x1fc35`
  - Rusty Chain Harness Ankles — Rusty Iron Chain Harness (Ankles) `Devious Devices - Expansion.esm:0x1e68e`
- **leather** (6)
  - Black Leather High Heels `Devious Devices - Expansion.esm:0x5859f`
  - Black Leather Slave Ballet Heels `Devious Devices - Expansion.esm:0x21cc2`
  - Red Leather High Heels `Devious Devices - Expansion.esm:0x58592`
  - Red Leather Slave Ballet Heels `Devious Devices - Expansion.esm:0x237be`
  - White Leather High Heels `Devious Devices - Expansion.esm:0x58590`
  - White Leather Slave Ballet Heels `Devious Devices - Expansion.esm:0x237c1`
- **other** (2)
  - Catsuit High Heels — Transparent Catsuit High Heels `Devious Devices - Expansion.esm:0x3d2dd`
  - Restrictive — Transparent Restrictive Boots `Devious Devices - Expansion.esm:0x47bfc`

## Suit

- **ebonite** (82)
  - **black** (23)
    - **boxbinder** (2)
      - Boxbinder — Black Ebonite Boxbinder `Devious Devices - Expansion.esm:0x56d6a`
      - Boxbinder Outfit — Black Ebonite Boxbinder Outfit `Devious Devices - Expansion.esm:0x572cf`
    - **catsuit** (1)
      - Catsuit — Black Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d2c4`
    - **hobble** (5)
      - Hobble Dress — Black Ebonite Hobble Dress `Devious Devices - Expansion.esm:0x247f4`
      - Hobble Dress Elegant — Black Ebonite Hobble Dress (Elegant) `Devious Devices - Expansion.esm:0x293a0`
      - Hobble Dress Extreme — Black Ebonite Hobble Dress (Extreme) `Devious Devices - Expansion.esm:0x24288`
      - Hobble Dress Extreme Open — Black Ebonite Hobble Dress (Extreme) (Open) `Devious Devices - Expansion.esm:0x2584b`
      - Hobble Dress Open — Black Ebonite Hobble Dress (Open) `Devious Devices - Expansion.esm:0x2582b`
    - **pet** (1)
      - Pet — Black Ebonite Pet Suit `Devious Devices - Expansion.esm:0x4c27f`
    - **straitjacket** (14)
      - Straitjacket — Black Ebonite Straitjacket `Devious Devices - Expansion.esm:0x2d9cc`
      - Straitjacket Legbinder — Black Ebonite Straitjacket (Legbinder) `Devious Devices - Expansion.esm:0x39c68`
      - Straitjacket Open — Black Ebonite Straitjacket (Open) `Devious Devices - Expansion.esm:0x39c6f`
      - Straitjacket Open, Legbinder — Black Ebonite Straitjacket (Open, Legbinder) `Devious Devices - Expansion.esm:0x39c6a`
      - Straitjacket Dress — Black Ebonite Straitjacket Dress `Devious Devices - Expansion.esm:0x3aca5`
      - Straitjacket Dress Cleavage — Black Ebonite Straitjacket Dress (Cleavage) `Devious Devices - Expansion.esm:0x82f`
      - Straitjacket Dress Open — Black Ebonite Straitjacket Dress (Open) `Devious Devices - Expansion.esm:0x831`
      - Straitjacket Dress Topless — Black Ebonite Straitjacket Dress (Topless) `Devious Devices - Expansion.esm:0x3acab`
      - Straitjacket Dress, Elegant — Black Ebonite Straitjacket Dress, Elegant `Devious Devices - Expansion.esm:0x806`
      - Straitjacket Dress, Elegant Open — Black Ebonite Straitjacket Dress, Elegant (Open) `Devious Devices - Expansion.esm:0x819`
      - Straitjacket Dress, Elegant Topless — Black Ebonite Straitjacket Dress, Elegant (Topless) `Devious Devices - Expansion.esm:0x1ddd`
      - Straitjacket, Catsuit — Black Ebonite Straitjacket, Catsuit `Devious Devices - Expansion.esm:0x234e`
      - Straitjacket, Catsuit Open — Black Ebonite Straitjacket, Catsuit (Open) `Devious Devices - Expansion.esm:0x2350`
      - Straitjacket, Catsuit Topless — Black Ebonite Straitjacket, Catsuit (Topless) `Devious Devices - Expansion.esm:0x2352`
  - **blue** (1)
    - Catsuit — Blue Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8e6`
  - **green** (2)
    - Dark Catsuit — Dark Green Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8ea`
    - Catsuit — Green Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8f2`
  - **grey** (2)
    - Dark Catsuit — Dark Grey Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8ec`
    - Light Catsuit — Light Grey Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8f4`
  - **orange** (1)
    - Catsuit — Orange Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8f6`
  - **pink** (1)
    - Catsuit — Pink Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8f8`
  - **purple** (1)
    - Catsuit — Purple Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8fa`
  - **red** (24)
    - **boxbinder** (2)
      - Boxbinder — Red Ebonite Boxbinder `Devious Devices - Expansion.esm:0x2429`
      - Boxbinder Outfit — Red Ebonite Boxbinder Outfit `Devious Devices - Expansion.esm:0x242d`
    - **catsuit** (2)
      - Dark Catsuit — Dark Red Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8ee`
      - Catsuit — Red Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8fc`
    - **hobble** (5)
      - Hobble Dress — Red Ebonite Hobble Dress `Devious Devices - Expansion.esm:0x2581d`
      - Hobble Dress Elegant — Red Ebonite Hobble Dress (Elegant) `Devious Devices - Expansion.esm:0x293a2`
      - Hobble Dress Extreme — Red Ebonite Hobble Dress (Extreme) `Devious Devices - Expansion.esm:0x25843`
      - Hobble Dress Extreme Open — Red Ebonite Hobble Dress (Extreme) (Open) `Devious Devices - Expansion.esm:0x25847`
      - Hobble Dress Open — Red Ebonite Hobble Dress (Open) `Devious Devices - Expansion.esm:0x25827`
    - **pet** (1)
      - Pet — Red Ebonite Pet Suit `Devious Devices - Expansion.esm:0x4c7e9`
    - **straitjacket** (14)
      - Straitjacket — Red Ebonite Straitjacket `Devious Devices - Expansion.esm:0x39c6e`
      - Straitjacket Legbinder — Red Ebonite Straitjacket (Legbinder) `Devious Devices - Expansion.esm:0x39c69`
      - Straitjacket Open, Legbinder — Red Ebonite Straitjacket (Open, Legbinder) `Devious Devices - Expansion.esm:0x39c6b`
      - Straitjacket Topless — Red Ebonite Straitjacket (Topless) `Devious Devices - Expansion.esm:0x39c70`
      - Straitjacket Dress — Red Ebonite Straitjacket Dress `Devious Devices - Expansion.esm:0x4e2ea`
      - Straitjacket Dress Cleavage — Red Ebonite Straitjacket Dress (Cleavage) `Devious Devices - Expansion.esm:0x839`
      - Straitjacket Dress Open — Red Ebonite Straitjacket Dress (Open) `Devious Devices - Expansion.esm:0x83b`
      - Straitjacket Dress Topless — Red Ebonite Straitjacket Dress (Topless) `Devious Devices - Expansion.esm:0x4e2ee`
      - Straitjacket Dress, Elegant — Red Ebonite Straitjacket Dress, Elegant `Devious Devices - Expansion.esm:0x80b`
      - Straitjacket Dress, Elegant Open — Red Ebonite Straitjacket Dress, Elegant (Open) `Devious Devices - Expansion.esm:0x81b`
      - Straitjacket Dress, Elegant Topless — Red Ebonite Straitjacket Dress, Elegant (Topless) `Devious Devices - Expansion.esm:0x1ddf`
      - Straitjacket, Catsuit — Red Ebonite Straitjacket, Catsuit `Devious Devices - Expansion.esm:0x2354`
      - Straitjacket, Catsuit Open — Red Ebonite Straitjacket, Catsuit (Open) `Devious Devices - Expansion.esm:0x2356`
      - Straitjacket, Catsuit Topless — Red Ebonite Straitjacket, Catsuit (Topless) `Devious Devices - Expansion.esm:0x2358`
  - **white** (24)
    - **boxbinder** (2)
      - Boxbinder — White Ebonite Boxbinder `Devious Devices - Expansion.esm:0x242b`
      - Boxbinder Outfit — White Ebonite Boxbinder Outfit `Devious Devices - Expansion.esm:0x242f`
    - **catsuit** (2)
      - Red+ Catsuit — Red+White Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8fe`
      - Catsuit — White Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d900`
    - **hobble** (5)
      - Hobble Dress — White Ebonite Hobble Dress `Devious Devices - Expansion.esm:0x2581f`
      - Hobble Dress Elegant — White Ebonite Hobble Dress (Elegant) `Devious Devices - Expansion.esm:0x293a4`
      - Hobble Dress Extreme — White Ebonite Hobble Dress (Extreme) `Devious Devices - Expansion.esm:0x25845`
      - Hobble Dress Extreme Open — White Ebonite Hobble Dress (Extreme) (Open) `Devious Devices - Expansion.esm:0x25849`
      - Hobble Dress Open — White Ebonite Hobble Dress (Open) `Devious Devices - Expansion.esm:0x25829`
    - **pet** (1)
      - Pet — White Ebonite Pet Suit `Devious Devices - Expansion.esm:0x4cd4d`
    - **straitjacket** (14)
      - Straitjacket — White Ebonite Straitjacket `Devious Devices - Expansion.esm:0x39c72`
      - Straitjacket Legbinder — White Ebonite Straitjacket (Legbinder) `Devious Devices - Expansion.esm:0x39c6d`
      - Straitjacket Open, Legbinder — White Ebonite Straitjacket (Open, Legbinder) `Devious Devices - Expansion.esm:0x39c6c`
      - Straitjacket Topless — White Ebonite Straitjacket (Topless) `Devious Devices - Expansion.esm:0x39c71`
      - Straitjacket Dress — White Ebonite Straitjacket Dress `Devious Devices - Expansion.esm:0x4e2ec`
      - Straitjacket Dress Cleavage — White Ebonite Straitjacket Dress (Cleavage) `Devious Devices - Expansion.esm:0x83d`
      - Straitjacket Dress Open — White Ebonite Straitjacket Dress (Open) `Devious Devices - Expansion.esm:0x83f`
      - Straitjacket Dress Topless — White Ebonite Straitjacket Dress (Topless) `Devious Devices - Expansion.esm:0x4e2f0`
      - Straitjacket Dress, Elegant — White Ebonite Straitjacket Dress, Elegant `Devious Devices - Expansion.esm:0x811`
      - Straitjacket Dress, Elegant Open — White Ebonite Straitjacket Dress, Elegant (Open) `Devious Devices - Expansion.esm:0x81d`
      - Straitjacket Dress, Elegant Topless — White Ebonite Straitjacket Dress, Elegant (Topless) `Devious Devices - Expansion.esm:0x1de1`
      - Straitjacket, Catsuit — White Ebonite Straitjacket, Catsuit `Devious Devices - Expansion.esm:0x235a`
      - Straitjacket, Catsuit Open — White Ebonite Straitjacket, Catsuit (Open) `Devious Devices - Expansion.esm:0x235c`
      - Straitjacket, Catsuit Topless — White Ebonite Straitjacket, Catsuit (Topless) `Devious Devices - Expansion.esm:0x235e`
  - **yellow** (1)
    - Catsuit — Yellow Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d902`
  - **other** (2)
    - Cyan Catsuit — Cyan Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8e8`
    - Golden Catsuit — Golden Ebonite Catsuit `Devious Devices - Expansion.esm:0x3d8f0`
- **leather** (51)
  - **black** (17)
    - Hobble Dress — Black Leather Hobble Dress `Devious Devices - Expansion.esm:0x2582d`
    - Hobble Dress Elegant — Black Leather Hobble Dress (Elegant) `Devious Devices - Expansion.esm:0x2939a`
    - Hobble Dress Extreme — Black Leather Hobble Dress (Extreme) `Devious Devices - Expansion.esm:0x20733`
    - Hobble Dress Extreme Open — Black Leather Hobble Dress (Extreme) (Open) `Devious Devices - Expansion.esm:0x25841`
    - Hobble Dress Open — Black Leather Hobble Dress (Open) `Devious Devices - Expansion.esm:0x2583b`
    - Pet — Black Leather Pet Suit `Devious Devices - Expansion.esm:0x4ace8`
    - Straitjacket — Black Leather Straitjacket `Devious Devices - Expansion.esm:0x39c73`
    - Straitjacket Legbinder — Black Leather Straitjacket (Legbinder) `Devious Devices - Expansion.esm:0x39c74`
    - Straitjacket Open, Legbinder — Black Leather Straitjacket (Open, Legbinder) `Devious Devices - Expansion.esm:0x39c78`
    - Straitjacket Topless — Black Leather Straitjacket (Topless) `Devious Devices - Expansion.esm:0x39c7e`
    - Straitjacket Dress — Black Leather Straitjacket Dress `Devious Devices - Expansion.esm:0x4e2f2`
    - Straitjacket Dress Cleavage — Black Leather Straitjacket Dress (Cleavage) `Devious Devices - Expansion.esm:0x829`
    - Straitjacket Dress Open — Black Leather Straitjacket Dress (Open) `Devious Devices - Expansion.esm:0x827`
    - Straitjacket Dress Topless — Black Leather Straitjacket Dress (Topless) `Devious Devices - Expansion.esm:0x4e2f4`
    - Straitjacket Dress, Elegant — Black Leather Straitjacket Dress, Elegant `Devious Devices - Expansion.esm:0x800`
    - Straitjacket Dress, Elegant Open — Black Leather Straitjacket Dress, Elegant (Open) `Devious Devices - Expansion.esm:0x81f`
    - Straitjacket Dress, Elegant Topless — Black Leather Straitjacket Dress, Elegant (Topless) `Devious Devices - Expansion.esm:0x1dd4`
  - **red** (17)
    - Hobble Dress — Red Leather Hobble Dress `Devious Devices - Expansion.esm:0x25834`
    - Hobble Dress Elegant — Red Leather Hobble Dress (Elegant) `Devious Devices - Expansion.esm:0x2939c`
    - Hobble Dress Extreme — Red Leather Hobble Dress (Extreme) `Devious Devices - Expansion.esm:0x2582f`
    - Hobble Dress Extreme Open — Red Leather Hobble Dress (Extreme) (Open) `Devious Devices - Expansion.esm:0x2583f`
    - Hobble Dress Open — Red Leather Hobble Dress (Open) `Devious Devices - Expansion.esm:0x25837`
    - Pet — Red Leather Pet Suit `Devious Devices - Expansion.esm:0x4b24c`
    - Straitjacket — Red Leather Straitjacket `Devious Devices - Expansion.esm:0x39c76`
    - Straitjacket Legbinder — Red Leather Straitjacket (Legbinder) `Devious Devices - Expansion.esm:0x39c75`
    - Straitjacket Open, Legbinder — Red Leather Straitjacket (Open, Legbinder) `Devious Devices - Expansion.esm:0x39c79`
    - Straitjacket Topless — Red Leather Straitjacket (Topless) `Devious Devices - Expansion.esm:0x39c7d`
    - Straitjacket Dress — Red Leather Straitjacket Dress `Devious Devices - Expansion.esm:0x4e2f6`
    - Straitjacket Dress Cleavage — Red Leather Straitjacket Dress (Cleavage) `Devious Devices - Expansion.esm:0x841`
    - Straitjacket Dress Open — Red Leather Straitjacket Dress (Open) `Devious Devices - Expansion.esm:0x843`
    - Straitjacket Dress Topless — Red Leather Straitjacket Dress (Topless) `Devious Devices - Expansion.esm:0x4e2fa`
    - Straitjacket Dress, Elegant — Red Leather Straitjacket Dress, Elegant `Devious Devices - Expansion.esm:0x809`
    - Straitjacket Dress, Elegant Open — Red Leather Straitjacket Dress, Elegant (Open) `Devious Devices - Expansion.esm:0x821`
    - Straitjacket Dress, Elegant Topless — Red Leather Straitjacket Dress, Elegant (Topless) `Devious Devices - Expansion.esm:0x1dd6`
  - **white** (17)
    - Hobble Dress — White Leather Hobble Dress `Devious Devices - Expansion.esm:0x25835`
    - Hobble Dress Elegant — White Leather Hobble Dress (Elegant) `Devious Devices - Expansion.esm:0x2939e`
    - Hobble Dress Extreme — White Leather Hobble Dress (Extreme) `Devious Devices - Expansion.esm:0x25831`
    - Hobble Dress Extreme Open — White Leather Hobble Dress (Extreme) (Open) `Devious Devices - Expansion.esm:0x2583d`
    - Hobble Dress Open — White Leather Hobble Dress (Open) `Devious Devices - Expansion.esm:0x25839`
    - Pet — White Leather Pet Suit `Devious Devices - Expansion.esm:0x4b24e`
    - Straitjacket — White Leather Straitjacket `Devious Devices - Expansion.esm:0x39c77`
    - Straitjacket Legbinder — White Leather Straitjacket (Legbinder) `Devious Devices - Expansion.esm:0x39c7b`
    - Straitjacket Open, Legbinder — White Leather Straitjacket (Open, Legbinder) `Devious Devices - Expansion.esm:0x39c7a`
    - Straitjacket Topless — White Leather Straitjacket (Topless) `Devious Devices - Expansion.esm:0x39c7c`
    - Straitjacket Dress — White Leather Straitjacket Dress `Devious Devices - Expansion.esm:0x4e2f8`
    - Straitjacket Dress Cleavage — White Leather Straitjacket Dress (Cleavage) `Devious Devices - Expansion.esm:0x845`
    - Straitjacket Dress Open — White Leather Straitjacket Dress (Open) `Devious Devices - Expansion.esm:0x847`
    - Straitjacket Dress Topless — White Leather Straitjacket Dress (Topless) `Devious Devices - Expansion.esm:0x4e2fc`
    - Straitjacket Dress, Elegant — White Leather Straitjacket Dress, Elegant `Devious Devices - Expansion.esm:0x80e`
    - Straitjacket Dress, Elegant Open — White Leather Straitjacket Dress, Elegant (Open) `Devious Devices - Expansion.esm:0x823`
    - Straitjacket Dress, Elegant Topless — White Leather Straitjacket Dress, Elegant (Topless) `Devious Devices - Expansion.esm:0x1dd8`
- **rope** (4)
  - Black Rope Body Restraint `Devious Devices - Expansion.esm:0x592b2`
  - Red Rope Body Restraint `Devious Devices - Expansion.esm:0x592b0`
  - Rope Body Restraint `Devious Devices - Expansion.esm:0x486e0`
  - White Rope Body Restraint `Devious Devices - Expansion.esm:0x592ae`
- **other** (4)
  - Simple Ropes Legs — Simple Ropes (Legs) `Devious Devices - Expansion.esm:0xa100b9`
  - Transparent Catsuit `Devious Devices - Expansion.esm:0x182e`
  - Transparent Catsuit `Devious Devices - Expansion.esm:0x3d2db`
  - Hobble Dress Extreme — Transparent Hobble Dress (Extreme) `Devious Devices - Expansion.esm:0x4970f`
