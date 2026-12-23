import qs.modules.iris.widgets

// A figure in Album's hand: the person's own weight, two steps bolder, so a number leads its card from across the room.
FaceFigure {
    id: root
    font.weight: Math.min(800, (root.face?.figureWeight ?? 400) + 200)
}
