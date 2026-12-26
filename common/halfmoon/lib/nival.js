.pragma library

// Nival, the assistant's mascot, drawn in letters: one letter is one pixel, and
// its colours are in Mascot.qml. Change a letter to change the drawing.
//   w bright   l snow   s shade   b frost   d dark   k eyes   c cheeks
//   f faint   ! warning   o dots   . nothing
// Two poses, each with five moods of two pictures. "ready" has a third: a blink.
// The moving ones (walk, stand, held, pet) are made from the first, see moved().
const art = {
    full: {
        ready: [
            [
                ".............................",
                ".............................",
                ".............................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll......",
                ".....lllllkklllllkklllls.....",
                ".....lllllkklllllkklllss.....",
                ".....llllllllllllllllsss.....",
                ".....llccllllklkllllccss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllllbllsssssssss...",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".........ddd.....ddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                ".............................",
                ".............................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll......",
                ".....lllllkklllllkklllls.....",
                ".....lllllkklllllkklllss.....",
                ".....llllllllllllllllsss.....",
                ".....llccllllklkllllccss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllllbllsssssssss...",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                ".........dddsssssddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                ".............................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwlllllllllllllll......",
                ".....lllllllllllllllllls.....",
                ".....lllllkklllllkklllss.....",
                ".....llllllllllllllllsss.....",
                ".....llccllllklkllllccss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllllbllsssssssss...",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".........ddd.....ddd.........",
                "............................."
            ]
        ],
        think: [
            [
                ".............................",
                "............o.o..............",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b........",
                "........b.b........b..bw.....",
                ".....wb..b.........b.b.......",
                ".......b.b........b..........",
                "..........b.......b..........",
                "..........bllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwllkklllllkkll.......",
                "......lwlllkklllllkklll......",
                ".....lllllllllllllllllls.....",
                ".....lllllllllllllllllss.....",
                ".....llllllllllllllllsss.....",
                ".....lllllllllkkllllssss.....",
                ".....llllllllllllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllllbllsssssssss...",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".........ddd.....ddd.........",
                "............................."
            ],
            [
                ".............................",
                "............o.o.o............",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b........",
                "........b.b........b..bw.....",
                ".....wb..b.........b.b.......",
                ".......b.b........b..........",
                "..........b.......b..........",
                "..........bllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwllkklllllkkll.......",
                "......lwlllkklllllkklll......",
                ".....lllllllllllllllllls.....",
                ".....lllllllllllllllllss.....",
                ".....llllllllllllllllsss.....",
                ".....lllllllllkkllllssss.....",
                ".....llllllllllllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllllbllsssssssss...",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".........ddd.....ddd.........",
                "............................."
            ]
        ],
        happy: [
            [
                ".............................",
                ".............................",
                ".....w.......................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b....w...",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..w.......b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwlllllllllllllll......",
                "..ss.lllllkklllllkklllls.ss..",
                "...s.llllkllklllkllkllss.s...",
                "....sllllllllllllllllssss....",
                ".....llccllllkkkllllccss.....",
                ".....lllllllllkllllsssss.....",
                ".....lllllllllllllssssss.....",
                ".....lllllllllbllsssssss.....",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".........ddd.....ddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                "......w.w...........w.w.w....",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                "...w.wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b.......w..",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwlllllllllllllll......",
                "..ss.lllllkklllllkklllls.ss..",
                "...s.llllkllklllkllkllss.s...",
                "....sllllllllllllllllssss....",
                ".....llccllllkkkllllccss.....",
                ".....lllllllllkllllsssss.....",
                ".....lllllllllllllssssss.....",
                ".....lllllllllbllsssssss.....",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".............................",
                ".........ddd.....ddd.........",
                "............................."
            ]
        ],
        ask: [
            [
                ".............................",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b.....!!.",
                "........b.b........b..bw..!!.",
                ".....wb..b.........b.b....!!.",
                ".......b.b........b.......!!.",
                "..........b.......b..........",
                "..........b...............!!.",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll......",
                ".....lllllkklllllkklllls.ss..",
                ".....lllllkklllllkklllss.s...",
                ".....llllllllllllllllssss....",
                ".....lllllllllklllllssss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllssssss.....",
                "...s.lllllllllbllsssssss.....",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".........ddd.....ddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b........",
                "........b.b........b..bw.....",
                ".....wb..b.........b.b.......",
                ".......b.b........b..........",
                "..........b.......b..........",
                "..........b..................",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll......",
                ".....lllllkklllllkklllls.ss..",
                ".....lllllkklllllkklllss.s...",
                ".....llllllllllllllllssss....",
                ".....lllllllllklllllssss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllssssss.....",
                "...s.lllllllllbllsssssss.....",
                "......llllllblblbssssss......",
                ".......llllllbbbssssss.......",
                ".......lllllblbsbsssss.......",
                ".........llllsbsssss.........",
                "..........llsssssss..........",
                ".........ddd.....ddd.........",
                "............................."
            ]
        ],
        sleep: [
            [
                ".............................",
                ".............................",
                ".............................",
                "...........................ff",
                "...........................ff",
                ".............................",
                ".............................",
                ".......................fff...",
                "........................f....",
                ".......................fff...",
                "........d...........d........",
                "......d.d...........d.d......",
                ".......dd...........dd.......",
                ".....dd..d.........d..dd.....",
                ".............................",
                "......lllllllllllllllll......",
                ".....llllwllllllllllllll.....",
                "....llllwllllllllllllllss....",
                "....lllwllllllllllllllsss....",
                "...llllllllllllllllllsssss...",
                "...lllllllllllllllllssssss...",
                "...lllllklklllllllksksssss...",
                "....lllllkllllllllsksssss....",
                "....lllclllllkkklsssscsss....",
                ".....lllllllllklssssssss.....",
                "......lllllllllssssssss......",
                "........llllllsssssss........",
                "..........lllssssss..........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                "...........................ff",
                "...........................ff",
                ".............................",
                ".............................",
                ".......................fff...",
                "........................f....",
                ".......................fff...",
                ".............................",
                ".............................",
                "........d...........d........",
                "......d.d...........d.d......",
                ".......dd...........dd.......",
                ".....dd..d.........d..dd.....",
                ".............................",
                ".....llllwllllllllllllll.....",
                "....llllwllllllllllllllss....",
                "....lllwllllllllllllllsss....",
                "...llllllllllllllllllsssss...",
                "...lllllllllllllllllssssss...",
                "...lllllklklllllllksksssss...",
                "....lllllkllllllllsksssss....",
                "....lllclllllkkklsssscsss....",
                ".....lllllllllklssssssss.....",
                ".......llllllllsssssss.......",
                ".........lllllssssss.........",
                "..............s..............",
                "............................."
            ]
        ]
    },
    sit: {
        ready: [
            [
                ".............................",
                ".............................",
                ".............................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll......",
                ".....lllllkklllllkklllls.....",
                ".....lllllkklllllkklllss.....",
                ".....llllllllllllllllsss.....",
                ".....llccllllklkllllccss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllblblbsssssssss...",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".................ddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                ".............................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll......",
                ".....lllllkklllllkklllls.....",
                ".....lllllkklllllkklllss.....",
                ".....llllllllllllllllsss.....",
                ".....llccllllklkllllccss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllblblbsssssssss...",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".........ddd.................",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                ".............................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwlllllllllllllll......",
                ".....lllllllllllllllllls.....",
                ".....lllllkklllllkklllss.....",
                ".....llllllllllllllllsss.....",
                ".....llccllllklkllllccss.....",
                ".....lllllllllkllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllblblbsssssssss...",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".................ddd.........",
                "............................."
            ]
        ],
        think: [
            [
                ".............................",
                ".............................",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b........",
                "........b.b........b..bw.....",
                ".....wb..b.........b.b.......",
                ".......b.b........b..........",
                "..........b.......b..........",
                "..........bllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwllkklllllkkll.......",
                "......lwlllkklllllkklll......",
                ".....lllllllllllllllllls.....",
                ".....lllllllllllllllllss.....",
                ".....llllllllllllllllsss.....",
                ".....lllllllllkkllllssss.....",
                ".....llllllllllllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllblblbsssssssss...",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".................ddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b........",
                "........b.b........b..bw.....",
                ".....wb..b.........b.b.......",
                ".......b.b........b..........",
                "..........b.......b..........",
                "..........bllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwllkklllllkkll.......",
                "......lwlllkklllllkklll......",
                ".....lllllllllllllllllls.....",
                ".....lllllllllllllllllss.....",
                ".....llllllllllllllllsss.....",
                ".....lllllllllkkllllssss.....",
                ".....llllllllllllllsssss.....",
                "....slllllllllllllsssssss....",
                "...sslllllllblblbsssssssss...",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".........ddd.................",
                "............................."
            ]
        ],
        happy: [
            [
                ".............................",
                ".............................",
                ".....w.......................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "..s...lwlllllllllllllll...s..",
                "...s.lllllkklllllkklllls.s...",
                "....sllllkllklllkllkllsss....",
                ".....llllllllllllllllsss.....",
                ".....llccllllkkkllllccss.....",
                ".....lllllllllkllllsssss.....",
                ".....lllllllllllllssssss.....",
                ".....lllllllblblbsssssss.....",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".................ddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                "......w.w...........w.w......",
                ".......bb..w.....w..bb.......",
                "........b.b.......b.b........",
                ".....wb..b.........b..bw.....",
                ".......b.b.........b.b.......",
                "..........b.......b..........",
                "..........b.......b..........",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwlllllllllllllll......",
                "..s..lllllkklllllkklllls..s..",
                "...s.llllkllklllkllkllss.s...",
                "....sllllllllllllllllssss....",
                ".....llccllllkkkllllccss.....",
                ".....lllllllllkllllsssss.....",
                ".....lllllllllllllssssss.....",
                ".....llllllllllllsssssss.....",
                "......lllllllllllssssss......",
                ".......lllllllllssssss.......",
                ".......llllllllsssssss.......",
                "........llllllsssssss........",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".........ddd.................",
                "............................."
            ]
        ],
        ask: [
            [
                ".............................",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b.....!!.",
                "........b.b........b..bw..!!.",
                ".....wb..b.........b.b....!!.",
                ".......b.b........b.......!!.",
                "..........b.......b..........",
                "..........b...............!!.",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll...s..",
                ".....lllllkklllllkklllls.s...",
                ".....lllllkklllllkklllsss....",
                ".....llllllllllllllllsss.....",
                ".....lllllllllklllllssss.....",
                "....slllllllllkllllsssss.....",
                "...s.lllllllllllllssssss.....",
                ".....lllllllblblbsssssss.....",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".........ddd.....ddd.........",
                "............................."
            ],
            [
                ".............................",
                ".............................",
                "....................w.w......",
                "......w.w........w..bb.......",
                ".......bb..w......b.b........",
                "........b.b........b..bw.....",
                ".....wb..b.........b.b.......",
                ".......b.b........b..........",
                "..........b.......b..........",
                "..........b..................",
                "..........lllllllll..........",
                ".........lwlllllllll.........",
                ".......llwllllllllllll.......",
                ".......lwlllllllllllll.......",
                "......lwllwklllllwkllll...s..",
                ".....lllllkklllllkklllls.s...",
                ".....lllllkklllllkklllsss....",
                ".....llllllllllllllllsss.....",
                ".....lllllllllklllllssss.....",
                "....slllllllllkllllsssss.....",
                "...s.lllllllllllllssssss.....",
                ".....lllllllblblbsssssss.....",
                "......lllllllbbbsssssss......",
                ".......lllllblbsbsssss.......",
                ".......lllllllssssssss.......",
                "........lllllssssssss........",
                ".........sss.....sss.........",
                ".........ddd.....ddd.........",
                ".........ddd.....ddd.........",
                "............................."
            ]
        ],
        sleep: [
            [
                ".............................",
                "...........................ff",
                "...........................ff",
                ".............................",
                ".............................",
                ".......................fff...",
                "........................f....",
                ".......................fff...",
                "........d...........d........",
                "......d.d...........d.d......",
                ".......dd...........dd.......",
                ".....dd..d.........d..dd.....",
                ".............................",
                "......lllllllllllllllll......",
                ".....llllwllllllllllllll.....",
                "....llllwllllllllllllllss....",
                "....lllwllllllllllllllsss....",
                "...llllllllllllllllllsssss...",
                "...lllllllllllllllllssssss...",
                "...lllllklklllllllksksssss...",
                "....lllllkllllllllsksssss....",
                "....lllclllllkkklsssscsss....",
                ".....lllllllllklssssssss.....",
                "......lllllllllssssssss......",
                "........llllllsssssss........",
                "..........lllssssss..........",
                ".............................",
                ".............................",
                ".............................",
                "............................."
            ],
            [
                "...........................ff",
                "...........................ff",
                ".............................",
                ".............................",
                ".......................fff...",
                "........................f....",
                ".......................fff...",
                ".............................",
                ".............................",
                "........d...........d........",
                "......d.d...........d.d......",
                ".......dd...........dd.......",
                ".....dd..d.........d..dd.....",
                ".............................",
                ".....llllwllllllllllllll.....",
                "....llllwllllllllllllllss....",
                "....lllwllllllllllllllsss....",
                "...llllllllllllllllllsssss...",
                "...lllllllllllllllllssssss...",
                "...lllllklklllllllksksssss...",
                "....lllllkllllllllsksssss....",
                "....lllclllllkkklsssscsss....",
                ".....lllllllllklssssssss.....",
                ".......llllllllsssssss.......",
                ".........lllllssssss.........",
                "..............s..............",
                ".............................",
                ".............................",
                ".............................",
                "............................."
            ]
        ]
    }
};

function width(pose) { return (art[pose] || art.full).ready[0][0].length; }
function height(pose) { return (art[pose] || art.full).ready[0].length; }

// The face slides to where it looks, dir -1, 0 or 1. The feet take turns when it
// walks, and in your hand they dangle under two round eyes.
const steps = { walk: 4, stand: 8, held: 2, pet: 2 };
function moved(name, step, dir) {
    const rows = art.full.ready[0].map(row => row.split(""));
    const set = (x, y, c) => { if (rows[y] && rows[y][x] && rows[y][x] !== ".") rows[y][x] = c; };
    const row = () => ".".repeat(29).split("");
    // The old face goes
    for (let y = 14; y < 17; y++)
        for (const x of [10, 11, 17, 18])
            set(x, y, "l");
    for (const q of [[7, 18], [8, 18], [13, 18], [15, 18], [14, 19]])
        set(q[0], q[1], "l");
    set(20, 18, "s");
    set(21, 18, "s");
    // and a new one comes
    const d = dir * 2;
    for (const x of [10, 17]) {
        if (name === "pet") {
            [[-1, 16], [0, 15], [1, 15], [2, 16]].forEach(q => set(x + q[0] + d, q[1], "k"));
        } else if (name === "stand" && step === 6) {
            set(x + d, 16, "k");
            set(x + 1 + d, 16, "k");
        } else {
            const top = name === "held" ? 13 : 14;
            for (let y = top; y < 17; y++) {
                set(x + d, y, "k");
                set(x + 1 + d, y, "k");
            }
            set(x + d, top, "w");
        }
    }
    for (const x of [7, 20])
        for (let i = name === "pet" ? -1 : 0; i < 2; i++) {
            set(x + i + d, 18, "c");
            if (name === "pet")
                set(x + i + d, 19, "c");
        }
    for (const q of name === "held" ? [[13, 19], [14, 18], [14, 20], [15, 19]] : [[13, 18], [15, 18], [14, 19]].concat(name === "pet" ? [[14, 18]] : []))
        set(q[0] + d, q[1], "k");
    const foot = (y, x) => { for (let i = 0; i < 3; i++) rows[y][x + i] = "d"; };
    rows[27] = row();
    rows[28] = row();
    let up = 0;
    if (name === "held") {
        for (let y = 27; y < 29; y++) {
            foot(y, 8 + step);
            foot(y, 18 - step);
        }
    } else if (name === "walk" && step % 2) {
        // One foot in the air, and the body a pixel higher
        up = 1;
        rows.shift();
        rows.push(row());
        foot(27, step === 1 ? 17 : 9);
        foot(26, step === 1 ? 9 + dir : 17 + dir);
    } else {
        foot(27, 9);
        foot(27, 17);
    }
    return { rows: rows, up: up };
}

// What it wears, from the date. In the southern half of the world the seasons
// are the other way round, but the feasts are not.
function look(date, south) {
    const m = date.getMonth() + 1;
    const d = date.getDate();
    if (m === 12 && d >= 18 && d <= 28)
        return "christmas";
    if ((m === 12 && d === 31) || (m === 1 && d === 1))
        return "newyear";
    if (m === 10 && d >= 25)
        return "halloween";
    const s = Math.floor((m % 12) / 3);
    return ["winter", "spring", "summer", "autumn"][south ? (s + 2) % 4 : s];
}
// Where the middle of the body is, and how far each antler has moved.
function place(pose, mood, at) {
    if (mood === "sleep")
        return { y: pose === "sit" ? 18 : 20, l: at, r: at, low: true };
    const y = mood === "happy" && at === 1 ? 17 : mood === "ready" && at === 1 && pose === "full" ? 19 : 18;
    return { y: y, l: mood === "think" ? 1 : 0, r: mood === "ask" ? -1 : 0, low: false };
}
// Extra pixels for a look, as [x, y, letter] on the drawing. More letters:
//   r scarf   R its shade   y yellow   g green   p pink   P its middle
//   O orange   n dark glass   N its shine
function extras(pose, mood, at, look, clock) {
    const o = place(pose, mood, at);
    const out = [];
    const put = (x, y, c) => out.push([14 + x, o.y + y, c]);
    // On an antler, side -1 or 1. Asleep, the antlers are shorter.
    const onAntler = (side, x, y, c) => out.push([14 + side * x, o.y + (side < 0 ? o.l : o.r) + y, c]);
    const tips = o.low ? [[9, -7], [6, -10], [8, -9]] : [[9, -11], [4, -13], [7, -13]];
    const scarf = (a, b) => {
        const top = o.low ? 5 : 3;
        const wide = o.low ? [9, 8] : [9, 8];
        for (let k = 0; k < 2; k++)
            for (let x = -wide[k]; x <= wide[k]; x++)
                put(x, top + k, Math.floor((x + 40) / 3) % 2 ? a : b);
        if (!o.low)
            for (let k = 0; k < 4; k++)
                for (let x = 4; x < 7; x++)
                    put(x + (at && mood !== "ready" ? (k > 1 ? 1 : 0) : 0), top + 2 + k, k === 3 ? (x === 5 ? b : a) : k % 2 ? a : b);
    };
    const flower = (side, x, y, c) => {
        [[0, -1], [-1, 0], [1, 0], [0, 1]].forEach(q => onAntler(side, x + q[0], y + q[1], c));
        onAntler(side, x, y, "P");
    };
    const ball = (side, t, c) => {
        onAntler(side, t[0], t[1] + 1, c);
        onAntler(side, t[0], t[1] + 2, c);
        onAntler(side, t[0] - 1, t[1] + 1, c);
        onAntler(side, t[0] - 1, t[1] + 2, "w");
    };
    if (look === "winter" || look === "christmas" || look === "newyear")
        scarf("r", "R");
    if (look === "christmas") {
        ball(-1, tips[0], "r");
        ball(1, tips[0], "y");
        ball(-1, tips[1], "g");
        ball(1, tips[1], "r");
    }
    if (look === "newyear") {
        // A paper hat between the antlers
        const base = o.low ? -7 : -9;
        [[0, 5], [0, 4], [1, 3], [1, 2], [2, 1], [2, 0]].forEach(q => {
            for (let x = -q[0]; x <= q[0]; x++)
                put(x, base - q[1], q[1] % 2 ? "y" : "p");
        });
        put(0, base - 6, "w");
    }
    if (look === "spring") {
        flower(-1, tips[2][0], tips[2][1], "p");
        flower(1, tips[0][0] - 1, tips[0][1], "p");
        flower(1, 4, tips[1][1] - 1, "w");
        onAntler(-1, 4, o.low ? -8 : -11, "g");
        onAntler(-1, 3, o.low ? -8 : -12, "g");
        onAntler(1, 6, o.low ? -8 : -10, "g");
    }
    if (look === "summer") {
        // Sunglasses, pushed up so you still see its eyes
        const y = o.low ? -6 : -8;
        for (const s of [-1, 1])
            ["OOOO", "OnNO", ".OO."].forEach((row, k) => {
                for (let i = 0; i < 4; i++)
                    if (row[i] !== ".")
                        put(s < 0 ? i - 5 : i + 2, y + k, row[i]);
            });
        put(-1, y, "O");
        put(0, y, "O");
        put(1, y, "O");
        flower(1, tips[2][0], tips[2][1], "y");
    }
    if (look === "autumn") {
        for (const q of [[-1, tips[0], "O"], [1, tips[2], "r"], [-1, tips[1], "y"], [1, tips[1], "O"]]) {
            onAntler(q[0], q[1][0], q[1][1], q[2]);
            onAntler(q[0], q[1][0] - 1, q[1][1], q[2]);
            onAntler(q[0], q[1][0], q[1][1] + 1, q[2]);
            onAntler(q[0], q[1][0] + 1, q[1][1] - 1, q[2]);
        }
        const y = o.low ? -7 : -9;
        [[-1, 0], [0, 0], [1, 0], [0, -1], [2, -1]].forEach(q => put(q[0], y + q[1], "O"));
        put(1, y - 1, "y");
    }
    if (look === "halloween") {
        const x = o.low ? 7 : 8;
        const y = o.low ? -8 : -10;
        for (let k = 0; k < 3; k++)
            for (let i = -2; i < 3; i++)
                if (!(k !== 1 && Math.abs(i) === 2 && k === 0))
                    onAntler(1, x + i, y + k, "O");
        onAntler(1, x, y - 1, "g");
        onAntler(1, x - 1, y + 1, "y");
        onAntler(1, x + 1, y + 1, "y");
        scarf("n", "O");
    }
    if (clock && mood === "ready") {
        // A watch in its paw while a timer runs
        for (let y = -2; y < 3; y++)
            for (let x = -2; x < 3; x++)
                if (Math.abs(x) + Math.abs(y) < 4)
                    put(11 + x, 5 + y, Math.abs(x) === 2 || Math.abs(y) === 2 ? "y" : "w");
        put(11, 5, "k");
        put(11, 4, "k");
        put(at ? 12 : 11, at ? 5 : 6, "k");
        put(11, 2, "y");
    }
    return out;
}

// Rows of the same colour, as { x, y, w, c }, for one moment of the drawing.
const made = {};
function runs(pose, mood, beat, look, clock, way) {
    const moves = steps[pose] !== undefined;
    const dir = moves ? Math.sign(way || 0) : 0;
    const frames = (art[pose] || art.full)[mood] || art.full.ready;
    const at = moves ? beat % steps[pose] : frames.length > 2 && beat % 8 === 6 ? 2 : beat % 2;
    const key = [pose, moves ? dir : mood, at, look || "", !!clock].join();
    if (made[key])
        return made[key];
    const out = [];
    const move = moves ? moved(pose, at, dir) : { rows: frames[at].map(row => row.split("")), up: 0 };
    const rows = move.rows;
    for (const p of look || clock ? (moves ? extras("full", "ready", 0, look, clock) : extras(pose, mood, at === 2 ? 0 : at, look, clock)) : [])
        if (rows[p[1] - move.up] && rows[p[1] - move.up][p[0]] !== undefined)
            rows[p[1] - move.up][p[0]] = p[2];
    rows.forEach((row, y) => {
        for (let x = 0; x < row.length; x++) {
            const last = out[out.length - 1];
            if (row[x] === ".")
                continue;
            if (last && last.y === y && last.c === row[x] && last.x + last.w === x)
                last.w++;
            else
                out.push({ x: x, y: y, w: 1, c: row[x] });
        }
    });
    return made[key] = out;
}
