let
    d1 = SparseCat([1, 2], [0.5, 0.5])
    d2 = SparseCat([:a, :b], [0.9, 0.1])
    d3 = IndependentProduct(d1, d2)

    # support and length
    @test Set(support(d3)) == Set([(1, :a), (1, :b), (2, :a), (2, :b)])
    @test length(d3) == 4

    # pdf factorizes over independent components
    @test pdf(d3, (1, :a)) ≈ 0.45
    @test pdf(d3, (2, :b)) ≈ 0.05
    @test pdf(d3, (3, :a)) == 0.0
    @test sum(pdf(d3, x) for x in support(d3)) ≈ 1.0

    # weighted_iterator covers the support with matching probabilities
    wi = Dict(weighted_iterator(d3))
    @test length(wi) == 4
    @test wi[(1, :a)] ≈ 0.45
    @test sum(values(wi)) ≈ 1.0

    # sampling returns support values and respects component probabilities
    rng = StableRNG(1)
    samples = [rand(rng, d3) for _ in 1:2000]
    @test all(x -> x in support(d3), samples)
    @test count(x -> x[2] == :a, samples) / length(samples) ≈ 0.9 atol = 0.05

    # mode is the most probable combination
    @test mode(IndependentProduct(SparseCat([1, 2], [0.8, 0.2]), BoolDistribution(0.9))) == (1, true)

    # non-tuple combine: pdf sums over combinations mapping to the same value
    dsum = IndependentProduct(SparseCat([1, 2], [0.5, 0.5]),
                              SparseCat([1, 2], [0.25, 0.75]);
                              combine = +)
    @test Set(support(dsum)) == Set([2, 3, 4])
    @test pdf(dsum, 2) ≈ 0.125
    @test pdf(dsum, 3) ≈ 0.5
    @test pdf(dsum, 4) ≈ 0.375
    @test rand(StableRNG(2), dsum) in [2, 3, 4]

    # single component and three components
    @test support(IndependentProduct(d1)) == [(1,), (2,)]
    d4 = IndependentProduct(d1, d2, BoolDistribution(0.3))
    @test length(d4) == 8
    @test pdf(d4, (1, :a, true)) ≈ 0.5 * 0.9 * 0.3

    @test_throws ArgumentError IndependentProduct()
end
