// Coordinates are flipped view points, shared by both ABIs.
// HIT x, y, width, height, target. Each legend includes its key and label.
    HIT 674, 584, 88, 36, LhitUndo
    HIT 779, 584, 92, 36, LhitReset
    HIT 889, 584, 82, 36, Lquit
    IFZERO RESULT, Lcommand
    HIT 635, 519, 276, 29, LhitReturn     // replay prompt
    GO LpressDone
Lcommand:
    HIT 865, 460, 91, 37, LhitReturn      // orange Return key
    GO LpressDone
LhitReturn:
    mov ARG0, 13
    GO Lforward
LhitUndo:
    mov ARG0, 117
    GO Lforward
LhitReset:
    mov ARG0, 114
    GO Lforward
