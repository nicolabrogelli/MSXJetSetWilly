;===========================================================================
; resources.asm - Static game resources: Rooms, Sprites and Font
;===========================================================================

RoomsListTable:
.TheOffLicenceLayout:              dw TheOffLicenceLayout              ; 00
.TheBridgeLayout:                  dw TheBridgeLayout                  ; 01
.UnderTheMegaTreeLayout:           dw UnderTheMegaTreeLayout           ; 02
.AtTheFootTheMegaTreeLayout:       dw AtTheFootTheMegaTreeLayout       ; 03
.TheDriveLayout:                   dw TheDriveLayout                   ; 04
.TheSecurityGuardLayout:           dw TheSecurityGuardLayout           ; 05
.CuckoosNestLayout:                dw CuckoosNestLayout                ; 06
.InsideTheMegaTrunkLayout:         dw InsideTheMegaTrunkLayout         ; 07
.OnABranchOverTheDriveLayout:      dw OnABranchOverTheDriveLayout      ; 08
.TheFrontDoorLayout:               dw TheFrontDoorLayout               ; 09
.TheHallLayout:                    dw TheHallLayout                    ; 10
.TreeTopLayout:                    dw TreeTopLayout                    ; 11
.OutALimbLayout:                   dw OutALimbLayout                   ; 12
.RescueEsmereldaLayout:            dw RescueEsmereldaLayout            ; 13
.IAmSureIHaveSeenThiBeforeLayout:  dw IAmSureIHaveSeenThiBeforeLayout  ; 14
.WeMustPerformQuirkafleegLayout:   dw WeMustPerformQuirkafleegLayout   ; 15
.UpOnTheBattlementsLayout:         dw UpOnTheBattlementsLayout         ; 16
.OntheRoofLayout:                  dw OntheRoofLayout                  ; 17
.TheForgottenAbbeyLayout:          dw TheForgottenAbbeyLayout          ; 18
.BallRoomEastLayout:               dw BallRoomEastLayout               ; 19
.BallRoomWestLayout:               dw BallRoomWestLayout               ; 20
.TotheKitchensMainStairwayLayout:  dw TotheKitchensMainStairwayLayout  ; 21
.TheKitchenLayout:                 dw TheKitchenLayout                 ; 22
.WestOfKitchenLayout:              dw WestOfKitchenLayout              ; 23
.ColdStoreLayout:                  dw ColdStoreLayout                  ; 24
.EastWallBaseLayout:               dw EastWallBaseLayout               ; 25
.TheChapelLayout:                  dw TheChapelLayout                  ; 26
.FirstLandingLayout:               dw FirstLandingLayout               ; 27
.TheNightmareRoomLayout:           dw TheNightmareRoomLayout           ; 28
.TheBanyanTreeLayout               dw TheBanyanTreeLayout              ; 29
.SwimmingPoolLayout:               dw SwimmingPoolLayout               ; 30
.HalfwayUpTheEastWallLayout:       dw HalfwayUpTheEastWallLayout       ; 31
.TheBathroomLayout:                dw TheBathroomLayout                ; 32
.TopLandingLayout:                 dw TopLandingLayout                 ; 33
.MastreBedRoomLayout:              dw MastreBedRoomLayout              ; 34
.ABitOfTreeLayout:                 dw ABitOfTreeLayout                 ; 35
.OrangeryLayout:                   dw OrangeryLayout                   ; 36
.PriestsHoleLayout:                dw PriestsHoleLayout                ; 37
.EmergencyGeneratorLayout:         dw EmergencyGeneratorLayout         ; 38
.DrJonesWillNeverBelieveThisLayout: dw DrJonesWillNeverBelieveThisLayout ; 39
.TheAtticLayout:                   dw TheAtticLayout                   ; 40
.UnderTheRoofLayout:               dw UnderTheRoofLayout               ; 41
.ConservatoryRoofLayout:           dw ConservatoryRoofLayout           ; 42
.OnTopOfTheHouseLayout:            dw OnTopOfTheHouseLayout            ; 43
.UnderTheDriveLayout:              dw UnderTheDriveLayout              ; 44
.TreeRootLayout:                   dw TreeRootLayout                   ; 45
.NomenLuniLayout:                  dw NomenLuniLayout                  ; 46
.TheWineCellarLayout:              dw TheWineCellarLayout              ; 47
.WatchTowerLayout:                 dw WatchTowerLayout                 ; 48
.ToolShedLayout:                   dw ToolShedLayout                   ; 49
.BackStairwayLayout:               dw BackStairwayLayout               ; 50
.BackDoorLayout:                   dw BackDoorLayout                   ; 51
.WestWingLayout:                   dw WestWingLayout                   ; 52
.WestBedroomLayout:                dw WestBedroomLayout                ; 53
.WestWingRoofLayout:               dw WestWingRoofLayout               ; 54
.AbovetheWestBedroomLayout:        dw AbovetheWestBedroomLayout        ; 55
.TheBeachLayout:                   dw TheBeachLayout                   ; 56
.TheYachtLayout:                   dw TheYachtLayout                   ; 57
.TheBowLayout:                     dw TheBowLayout                     ; 58
RoomsListTableEnd:

; --- Inclusione dei 59 Livelli (Stanze) ---
RoomsStart:
    include "../rooms/TheOffLicence.asm"               ; ID 00
    include "../rooms/TheBridge.asm"                   ; ID 01
    include "../rooms/UnderTheMegaTree.asm"            ; ID 02
    include "../rooms/AtTheFootTheMegaTree.asm"        ; ID 03
    include "../rooms/TheDrive.asm"                    ; ID 04
    include "../rooms/TheSecurityGuard.asm"            ; ID 05
    include "../rooms/CuckoosNest.asm"                 ; ID 06
    include "../rooms/InsideTheMegaTrunk.asm"          ; ID 07
    include "../rooms/OnABranchOverTheDrive.asm"       ; ID 08
    include "../rooms/TheFrontDoor.asm"                ; ID 09
    include "../rooms/TheHall.asm"                     ; ID 10
    include "../rooms/TreeTop.asm"                     ; ID 11
    include "../rooms/OutALimb.asm"                    ; ID 12
    include "../rooms/RescueEsmerelda.asm"             ; ID 13
    include "../rooms/IAmSureIHaveSeenThiBefore.asm"   ; ID 14
    include "../rooms/WeMustPerformQuirkafleeg.asm"    ; ID 15
    include "../rooms/UpOnTheBattlements.asm"          ; ID 16
    include "../rooms/OntheRoof.asm"                   ; ID 17
    include "../rooms/TheForgottenAbbey.asm"           ; ID 18
    include "../rooms/BallRoomEast.asm"                ; ID 19
    include "../rooms/BallRoomWest.asm"                ; ID 20
    include "../rooms/TotheKitchensMainStairway.asm"   ; ID 21
    include "../rooms/TheKitchen.asm"                  ; ID 22
    include "../rooms/WestofKitchen.asm"               ; ID 23
    include "../rooms/ColdStore.asm"                   ; ID 24
    include "../rooms/EastWallBase.asm"                ; ID 25
    include "../rooms/TheChapel.asm"                   ; ID 26
    include "../rooms/FirstLanding.asm"                ; ID 27
    include "../rooms/TheNightmareRoom.asm"            ; ID 28
    include "../rooms/TheBanyanTree.asm"               ; ID 29
    include "../rooms/SwimmingPool.asm"                ; ID 30
    include "../rooms/HalfwayUpTheEastWall.asm"        ; ID 31
    include "../rooms/TheBathroom.asm"                 ; ID 32
    include "../rooms/TopLanding.asm"                  ; ID 33
    include "../rooms/MasterBedRoom.asm"               ; ID 34
    include "../rooms/ABitOfTree.asm"                  ; ID 35
    include "../rooms/Orangery.asm"                    ; ID 36
    include "../rooms/PriestsHole.asm"                 ; ID 37
    include "../rooms/EmergencyGenerator.asm"          ; ID 38
    include "../rooms/DrJonesWillNeverBelieveThis.asm" ; ID 39
    include "../rooms/TheAttic.asm"                    ; ID 40
    include "../rooms/UnderTheRoof.asm"                ; ID 41
    include "../rooms/ConservatoryRoof.asm"            ; ID 42
    include "../rooms/OnTopOfTheHouse.asm"             ; ID 43
    include "../rooms/UnderTheDrive.asm"               ; ID 44
    include "../rooms/TreeRoot.asm"                    ; ID 45
    include "../rooms/NomenLuni.asm"                   ; ID 46
    include "../rooms/TheWineCellar.asm"               ; ID 47
    include "../rooms/WatchTower.asm"                  ; ID 48
    include "../rooms/ToolShed.asm"                    ; ID 49
    include "../rooms/BackStairway.asm"                ; ID 50
    include "../rooms/BackDoor.asm"                    ; ID 51
    include "../rooms/WestWing.asm"                    ; ID 52
    include "../rooms/WestBedroom.asm"                 ; ID 53
    include "../rooms/WestWingRoof.asm"                ; ID 54
    include "../rooms/AbovetheWestBedroom.asm"         ; ID 55
    include "../rooms/TheBeach.asm"                    ; ID 56
    include "../rooms/TheYacht.asm"                    ; ID 57
    include "../rooms/TheBow.asm"                      ; ID 58

; --- Grafica Guardiani e Willy ---
    include "../data/datasprite.asm"
; Font: il gioco usa direttamente il generatore di caratteri del BIOS MSX ($0004)
