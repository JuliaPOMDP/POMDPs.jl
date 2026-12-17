let
    gw = LegacyGridWorld(sx=2, sy=2, rs=[GridWorldState(1,1)], rv=[10.0])

    pvec = fill(GridWorldAction(:left), 5)

    solver = VectorSolver(pvec)

    p = solve(solver, gw)

    io = IOBuffer()
    d = TextDisplay(io)
    display(d, p)
    @test length(split(String(take!(io)), '\n')) in [6,7] # length different in julia 1.8

    for s1 in states(gw)
        @test action(p, s1) == GridWorldAction(:left)
    end

    p2 = VectorPolicy(gw, pvec)
    for s2 in states(gw)
        @test action(p2, s2) == GridWorldAction(:left)
    end

    p3 = ValuePolicy(gw)
    for s2 in states(gw)
        @inferred(action(p3, s2)) isa GridWorldAction
    end

    io = IOBuffer()
    d = TextDisplay(io)
    display(d, p3)
    @test length(split(String(take!(io)), '\n')) in [6,7]
end

let
    # ValuePolicy on a POMDP: DiscreteUpdater and QMDP belief action (#548)
    tiger = TigerPOMDP()
    # rows are states (tiger left, tiger right),
    # columns are actions (listen=0, open left=1, open right=2)
    table = [6.0 -10.0 10.0;
             6.0  10.0 -10.0]
    p = ValuePolicy(tiger, table)

    @test action(p, false) == 2 # tiger left -> open right
    @test action(p, true) == 1 # tiger right -> open left
    @test actionvalues(p, false) == table[1, :]

    up = updater(p)
    @test up isa DiscreteUpdater

    # uncertain belief: expected values are [6, 0, 0], so listen (QMDP),
    # even though listening is not the best action in either state
    b = DiscreteBelief(tiger, [0.5, 0.5])
    @test actionvalues(p, b) == [6.0, 0.0, 0.0]
    @test action(p, b) == 0

    # confident belief: expected values are [6, -8, 8], so open right
    b2 = DiscreteBelief(tiger, [0.9, 0.1])
    @test actionvalues(p, b2) ≈ [6.0, -8.0, 8.0]
    @test action(p, b2) == 2

    # the updater returned by the policy produces beliefs it can act on
    bp = update(up, b, 0, true)
    @test bp isa DiscreteBelief
    @test sum(bp.b) ≈ 1.0
    @test action(p, bp) in ordered_actions(tiger)
end
