### Vector Policy ###
# maintained by @zsunberg and @etotheipluspi

"""
    VectorPolicy{S,A}
A generic MDP policy that consists of a vector of actions. The entry at `stateindex(mdp, s)` is the action that will be taken in state `s`.

# Fields
- `mdp::MDP{S,A}` the MDP problem
- `act::Vector{A}` a vector of size |S| mapping state indices to actions
"""
mutable struct VectorPolicy{S,A} <: Policy
    mdp::MDP{S,A}
    act::Vector{A}
end

action(p::VectorPolicy, s) = p.act[stateindex(p.mdp, s)]

"""
    VectorSolver{A}
Solver for VectorPolicy. Doesn't do any computation - just sets the action vector.

# Fields 
- `act::Vector{A}` the action vector
"""
mutable struct VectorSolver{A}
    act::Vector{A}
end

function solve(s::VectorSolver{A}, mdp::MDP{S,A}) where {S,A}
    return VectorPolicy{S,A}(mdp, s.act)
end

function Base.show(io::IO, mime::MIME"text/plain", p::VectorPolicy)
    summary(io, p)    
    println(io, ':')
    ds = get(io, :displaysize, displaysize(io))
    ioc = IOContext(io, :displaysize=>(first(ds)-1, last(ds)))
    showpolicy(ioc, mime, p.mdp, p)
end

"""
    ValuePolicy(mdp)
    ValuePolicy(mdp, value_table)
    ValuePolicy(mdp, value_table, act)

A generic policy that consists of a table of values for state-action pairs.
The entry at `value_table[stateindex(mdp, s), actionindex(mdp, a)]` is the
value of taking action `a` in state `s`, and `action(policy, s)` returns the
action with the highest value in state `s`.

If `value_table` is not provided, it is initialized to zeros with one row per
state and one column per action. It is expected that the order of the actions
in the value table is consistent with the order of the actions in `act`. If
`act` is not explicitly set in the construction, `act` is ordered according
to `actionindex`.

When `mdp` is a POMDP, `updater(policy)` returns a `DiscreteUpdater`, and
`action(policy, b)` for a `DiscreteBelief` `b` returns the QMDP action: the
action with the highest expected value under the belief,
`argmax_a sum_s b(s) * value_table[stateindex(mdp, s), actionindex(mdp, a)]`.

# Fields
- `mdp::P` the MDP or POMDP problem
- `value_table::T` the value table as a |S|x|A| matrix
- `act::Vector{A}` the possible actions, in the order of the columns of `value_table`
"""
struct ValuePolicy{P<:Union{POMDP,MDP}, T<:AbstractMatrix{Float64}, A} <: Policy
    mdp::P
    value_table::T
    act::Vector{A}
end
function ValuePolicy(mdp::Union{MDP,POMDP}, value_table=zeros(length(states(mdp)), length(actions(mdp))))
    return ValuePolicy(mdp, value_table, ordered_actions(mdp))
end

action(p::ValuePolicy, s) = p.act[argmax(p.value_table[stateindex(p.mdp, s),:])]

actionvalues(p::ValuePolicy, s) = p.value_table[stateindex(p.mdp, s), :]

updater(p::ValuePolicy{<:POMDP}) = DiscreteUpdater(p.mdp)

# QMDP action for a belief: maximize the expected value under the belief
function actionvalues(p::ValuePolicy{<:POMDP}, b::DiscreteBelief)
    return vec(beliefvec(p.mdp, size(p.value_table, 1), b)' * p.value_table)
end

action(p::ValuePolicy{<:POMDP}, b::DiscreteBelief) = p.act[argmax(actionvalues(p, b))]

function Base.show(io::IO, mime::MIME"text/plain", p::ValuePolicy{M}) where M <: MDP
    summary(io, p)
    println(io, ':')
    ds = get(io, :displaysize, displaysize(io))
    ioc = IOContext(io, :displaysize=>(first(ds)-1, last(ds)))
    showpolicy(io, mime, p.mdp, p)
end
