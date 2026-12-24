"""
    IndependentProduct(dists...; combine=tuple)

Create a distribution over combinations of independent component distributions.

Each component distribution is sampled independently and the sampled values are
passed to `combine` to produce a value of the product distribution. By default
`combine=tuple`, so values are tuples with one entry per component.

This is a native POMDPTools distribution: it works with component distributions
over arbitrary (including non-numerical) values, such as `SparseCat` over
symbols combined with a `BoolDistribution`, which `Distributions.ProductDistribution`
cannot represent.

`support`, `pdf`, `weighted_iterator`, and `mode` enumerate the Cartesian
product of the component supports, so they are only practical when every
component has a small, finite support. `rand` does not enumerate anything and
works with any component distributions that support `rand`.

# Example
```julia-repl
julia> d1 = SparseCat([1, 2], [0.5, 0.5]);

julia> d2 = SparseCat([:a, :b], [0.9, 0.1]);

julia> d3 = IndependentProduct(d1, d2);

julia> rand(d3) # might return (1, :a)

julia> pdf(d3, (1, :a))
0.45
```
"""
struct IndependentProduct{D <: Tuple, F}
    dists::D
    combine::F
end

function IndependentProduct(dists...; combine = tuple)
    isempty(dists) && throw(ArgumentError("IndependentProduct requires at least one component distribution"))
    return IndependentProduct(dists, combine)
end

function rand(rng::AbstractRNG, s::Random.SamplerTrivial{<:IndependentProduct})
    d = s[]
    return d.combine(map(di -> rand(rng, di), d.dists)...)
end

function support(d::IndependentProduct)
    supports = map(support, d.dists)
    return [d.combine(vals...) for vals in Iterators.product(supports...)]
end

Base.length(d::IndependentProduct) = prod(map(length, d.dists))

function weighted_iterator(d::IndependentProduct)
    iterators = map(weighted_iterator, d.dists)
    return (d.combine(map(first, pairs)...) => prod(map(last, pairs))
            for pairs in Iterators.product(iterators...))
end

function pdf(d::IndependentProduct, x)
    if d.combine === tuple && x isa Tuple && length(x) == length(d.dists)
        return prod(map(pdf, d.dists, x))
    end
    # General combine: several component combinations may map to the same
    # value, so sum the probabilities of all of them.
    p = 0.0
    for (val, prob) in weighted_iterator(d)
        if isequal(val, x)
            p += prob
        end
    end
    return p
end

function mode(d::IndependentProduct)
    bestp = -Inf
    bestv = nothing
    for (val, prob) in weighted_iterator(d)
        if prob > bestp
            bestp = prob
            bestv = val
        end
    end
    return bestv
end
