/*
 * Common AppKit launch sequence for the two native ABIs. Each operation
 * expands into calls to the Objective-C runtime in the including file.
 * APP, OBJ, CTL, TMP and AUX are nonvolatile registers. ARG0..ARG4 are
 * integer argument registers. SELECT puts a registered selector in ARG1.
 */
    CLASS APP, Lapplication
    IFZERO APP, LlaunchFailure
    SEND APP, Lshared
    mov APP, RESULT
    SEND1 APP, Lpolicy, 0             // NSApplicationActivationPolicyRegular

    // Main menu. AppKit handles Command-Q even outside the game view.
    CLASS OBJ, Lmenu
    SEND OBJ, Lnew
    mov OBJ, RESULT
    STRING CTL, Lempty
    SELECT LaddItem
    mov ARG0, OBJ
    mov ARG2, CTL
    mov ARG3, 0
    mov ARG4, CTL
    CALL _objc_msgSend
    mov CTL, RESULT
    CLASS TMP, Lmenu
    SEND TMP, Lnew
    mov TMP, RESULT
    SEND1 CTL, Lsubmenu, TMP
    SEND1 APP, LmainMenu, OBJ
    STRING OBJ, LquitTitle
    STRING CTL, LletterQ
    SELECT Lterminate
    mov AUX, ARG1
    SELECT LaddItem
    mov ARG0, TMP
    mov ARG2, OBJ
    mov ARG3, AUX
    mov ARG4, CTL
    CALL _objc_msgSend
    mov AUX, RESULT
    SEND1 AUX, Ltarget, APP

    // One NSView subclass doubles as application delegate.
    CLASS OBJ, LbaseView
    mov ARG0, OBJ
    ADDR ARG1, LflightView
    mov ARG2, 0
    CALL _objc_allocateClassPair
    mov OBJ, RESULT
    IFZERO OBJ, LlaunchFailure
    METHOD Lflipped, Lyes, Lbool
    METHOD Laccept, Lyes, Lbool
    METHOD LdrawRect, Lpaint, LrectType
    METHOD LkeyDown, Lpress, LeventType
    METHOD LmouseDown, Lclick, LeventType
    METHOD LwhenClosed, Lyes, LboolObject
    mov ARG0, OBJ
    CALL _objc_registerClassPair

    CALL _startFlight
    SEND OBJ, Lalloc
    mov CTL, RESULT
    SELECT LinitFrame
    RECT
    mov ARG0, CTL
    CALL _objc_msgSend
    mov CTL, RESULT
    IFZERO CTL, LlaunchFailure
    SEND1 APP, Ldelegate, CTL

    CLASS OBJ, Lwindow
    SEND OBJ, Lalloc
    mov OBJ, RESULT
    SELECT LinitWindow
    RECT
    mov ARG0, OBJ
    mov ARG2, 7                       // titled, closable, miniaturizable
    mov ARG3, 2                       // NSBackingStoreBuffered
    mov ARG4, 0                       // create backing store now
    CALL _objc_msgSend
    mov OBJ, RESULT
    IFZERO OBJ, LlaunchFailure
    STRING TMP, Lcaption
    SEND1 OBJ, LsetTitle, TMP
    SEND1 OBJ, Lcontent, CTL
    SEND OBJ, Lcenter
    SEND1 OBJ, Lfirst, CTL
    SEND1 OBJ, Lshow, 0
    SEND1 APP, Lactivate, 1
    SEND APP, Lrun
