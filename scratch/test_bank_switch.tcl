after realtime 6.5 {
    # Press Enter to start game
    keymatrixdown 7 128
    after realtime 0.5 {
        keymatrixup 7 128
        after realtime 2.0 {
            set f [open [file normalize "scratch/bank_test_log.txt"] w]
            
            set r [debug read memory 0xC026]
            set b [debug read memory 0xC871]
            set rptr_l [debug read memory 0xC030]
            set rptr_h [debug read memory 0xC031]
            set rptr [expr {$rptr_l | ($rptr_h << 8)}]
            puts $f [format "INITIAL (The Bathroom): room=%d, bank=%d, room_ptr=0x%04X" $r $b $rptr]
            flush $f
            
            # Press A (Row 2, Bit 6 = 64) to go prev room: 32 -> 31
            keymatrixdown 2 64
            after realtime 0.3 {
                keymatrixup 2 64
                after realtime 0.5 {
                    set r [debug read memory 0xC026]
                    set b [debug read memory 0xC871]
                    puts $f [format "AFTER 1st A: room=%d, bank=%d" $r $b]
                    flush $f
                    
                    # Press A: 31 -> 30
                    keymatrixdown 2 64
                    after realtime 0.3 {
                        keymatrixup 2 64
                        after realtime 0.5 {
                            set r [debug read memory 0xC026]
                            set b [debug read memory 0xC871]
                            puts $f [format "AFTER 2nd A: room=%d, bank=%d" $r $b]
                            flush $f
                            
                            # Press A: 30 -> 29 (Crossing Bank 2 -> Bank 1!)
                            keymatrixdown 2 64
                            after realtime 0.3 {
                                keymatrixup 2 64
                                after realtime 1.0 {
                                    set r [debug read memory 0xC026]
                                    set b [debug read memory 0xC871]
                                    puts $f [format "AFTER 3rd A (cross to Bank 1): room=%d, bank=%d" $r $b]
                                    flush $f
                                    screenshot [file normalize "scratch/room29_bank1.png"]
                                    
                                    # Press Q (Row 4, Bit 6 = 64): 29 -> 30 (Crossing Bank 1 -> Bank 2!)
                                    keymatrixdown 4 64
                                    after realtime 0.3 {
                                        keymatrixup 4 64
                                        after realtime 1.0 {
                                            set r [debug read memory 0xC026]
                                            set b [debug read memory 0xC871]
                                            puts $f [format "AFTER Q (cross back to Bank 2): room=%d, bank=%d" $r $b]
                                            flush $f
                                            screenshot [file normalize "scratch/room30_bank2.png"]
                                            close $f
                                            exit
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
