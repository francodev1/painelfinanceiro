enum AddTabRouter {
    // Dado o valor atual da seleção e o valor que o usuário tocou, decide
    // a seleção real (nunca `.add`) e se a sheet de "Adicionar" deve abrir.
    static func handle(current: TabSelection, tapped: TabSelection) -> (selection: TabSelection, showAddSheet: Bool) {
        if tapped == .add {
            return (current, true)
        }
        return (tapped, false)
    }
}
