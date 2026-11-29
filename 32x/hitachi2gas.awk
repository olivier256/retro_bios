# hitachi2gas.awk : syntaxe Hitachi/Renesas SH -> GNU as
# usage : awk -f hitachi2gas.awk boot.asm > boot.s

function flush() {
    if (pending != "") { print pending; pending = "" }
}

{
    code = $0; cmt = ""

    # commentaires : ';' -> '!'
    i = index($0, ";")
    if (i > 0) { code = substr($0, 1, i - 1); cmt = "!" substr($0, i + 1) }

    # hexadécimal : $1F -> 0x1F
    while (match(code, /\$[0-9A-Fa-f]+/))
        code = substr(code, 1, RSTART - 1) "0x" substr(code, RSTART + 1, RLENGTH - 1) substr(code, RSTART + RLENGTH)

    # DC.L / DC.W / DC.B -> .long / .word / .byte
    isLong = 0
    if (match(code, /[Dd][Cc]\.[LlWwBb]([ \t]|$)/)) {
        t = tolower(substr(code, RSTART + 3, 1))
        dir = (t == "l") ? ".long" : (t == "w") ? ".word" : ".byte"
        isLong = (t == "l")
        code = substr(code, 1, RSTART - 1) dir substr(code, RSTART + 4)
    }

    out = code cmt

    # ligne ne contenant qu'un label : on la retient (le .balign doit passer avant)
    if (code ~ /^[A-Za-z_.][A-Za-z0-9_.]*:[ \t]*$/) {
        flush()
        pending = out
        next
    }

    if (isLong) print "\t.balign 4"
    flush()
    print out
}

END { flush() }