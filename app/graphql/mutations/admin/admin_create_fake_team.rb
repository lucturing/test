module Mutations
  module Admin
    class AdminCreateFakeTeam < BaseMutation
      argument :persona, String, required: true
      argument :include_bills, Boolean, required: false
      argument :include_goals, Boolean, required: false

      field :id, ID, null: true

      def resolve(persona:, include_bills: false, include_goals: false)
        unless current_admin
          return(
            OpenStruct.new(
              admin_note: nil,
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        if ENV['SERVER_ENV'] == 'production'
          return(
            OpenStruct.new(
              admin_note: nil,
              ok: false,
              errors: [error_response('admin', 'not happenin in prod homie')]
            )
          )
        end
        job =
          ::FakeGenerator.create(
            job_type: 'team',
            job_data: {
              persona: persona,
              include_bills: include_bills,
              include_goals: include_goals
            }
          )
        Fake::GeneratorJob.perform_later(id: job.id)

        OpenStruct.new(id: job.id)
      end
    end
  end
end
