! Active Inference Implementation in Fortran
!
! Perception minimizes variational free energy and planning minimizes expected
! free energy, as defined in ../FREE_ENERGY.md.

program active_inference
    implicit none

    integer, parameter :: num_states = 4
    integer, parameter :: num_observations = 3
    integer, parameter :: num_actions = 2
    integer, parameter :: num_cycles = 5
    integer, parameter :: observations(num_cycles) = [1, 2, 3, 1, 2]

    ! P(o|s); reshape fills one state (column) at a time
    real(8), parameter :: a_matrix(num_observations, num_states) = reshape( &
        [0.8d0, 0.1d0, 0.1d0, &
         0.1d0, 0.8d0, 0.1d0, &
         0.1d0, 0.1d0, 0.8d0, &
         0.3d0, 0.4d0, 0.3d0], [num_observations, num_states])
    ! Probability of staying, and of moving to the next state, for each action
    real(8), parameter :: b_matrix(2, num_actions) = reshape( &
        [0.9d0, 0.1d0, &
         0.1d0, 0.9d0], [2, num_actions])
    ! Log preferences over observations
    real(8), parameter :: c_vector(num_observations) = [0.0d0, 0.5d0, 0.0d0]

    real(8) :: beliefs(num_states), prior(num_states), efe(num_actions), vfe
    integer :: cycle_index, observation, action

    print '(a)', "Fortran Active Inference Demo"
    prior = 1.0d0 / num_states

    do cycle_index = 1, num_cycles
        observation = observations(cycle_index)
        beliefs = posterior(prior, observation)
        vfe = variational_free_energy(beliefs, prior, observation)
        do action = 1, num_actions
            efe(action) = expected_free_energy(beliefs, action)
        end do
        action = minloc(efe, dim=1)
        print '(a,i0,a,i0,a,f6.4,a,f6.4,a,f6.4,a,i0,a,3(f6.4,a),f6.4,a)', &
            "Cycle ", cycle_index, ": Observation=", observation, ", VFE=", vfe, &
            ", EFE=[", efe(1), ", ", efe(2), "], Action=", action, ", Beliefs=[", &
            beliefs(1), ", ", beliefs(2), ", ", beliefs(3), ", ", beliefs(4), "]"
        ! The predicted beliefs become the next prior.
        prior = predict_beliefs(beliefs, action)
    end do

contains

    ! Exact posterior q(s) proportional to P(o|s) p(s)
    pure function posterior(p, observation) result(q)
        real(8), intent(in) :: p(num_states)
        integer, intent(in) :: observation
        real(8) :: q(num_states)

        q = a_matrix(observation, :) * p
        q = q / sum(q)
    end function

    ! Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
    pure function variational_free_energy(q, p, observation) result(vfe)
        real(8), intent(in) :: q(num_states), p(num_states)
        integer, intent(in) :: observation
        real(8) :: vfe

        vfe = sum(q * (log(q) - log(p) - log(a_matrix(observation, :))))
    end function

    ! q(s'|a)
    pure function predict_beliefs(q, action) result(predicted)
        real(8), intent(in) :: q(num_states)
        integer, intent(in) :: action
        real(8) :: predicted(num_states)

        predicted = b_matrix(1, action) * q + b_matrix(2, action) * cshift(q, -1)
    end function

    ! Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
    pure function expected_free_energy(q, action) result(g)
        real(8), intent(in) :: q(num_states)
        integer, intent(in) :: action
        real(8) :: g, predicted(num_states), q_o(num_observations)

        predicted = predict_beliefs(q, action)
        q_o = matmul(a_matrix, predicted)
        g = sum(q_o * (log(q_o) - (c_vector - log(sum(exp(c_vector)))))) &
            - sum(matmul(a_matrix * log(a_matrix), predicted))
    end function

end program active_inference
