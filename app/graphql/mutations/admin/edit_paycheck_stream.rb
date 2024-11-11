module Mutations
  module Admin
    class EditPaycheckStream < BaseMutation
      graphql_name 'AdminEditPaycheckStream'
      description 'Archives/unarchives a paycheck stream'

      argument :paycheck_stream_id,
               ID,
               required: false,
               description: 'The ID of the paycheck stream being edited'
      argument :archived,
               Boolean,
               required: false,
               description: 'Whether the paycheck stream should be archived or unarchived'

      field :ok, Boolean, null: true
      field :paycheck_stream, Types::AdminPaycheckStreamType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(paycheck_stream_id:, archived: nil)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              paycheck_stream: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        paycheck_stream =
          PaycheckStream.find_by(id: paycheck_stream_id)

        if paycheck_stream.blank?
          return OpenStruct.new(
            ok: false,
            paycheck_stream: nil,
            errors: [error_response('paycheck_stream_id',
                                    'could not be found')]
          )
        end

        if archived.nil?
          return(
            OpenStruct.new(
              ok: true,
              paycheck_stream:,
              errors: []
            )
          )
        end

        if archived
          paycheck_stream.archive!(archiver: current_admin)
        else
          paycheck_stream.unarchive!
        end

        OpenStruct.new(
          ok: true,
          paycheck_stream:,
          errors: []
        )
      end
    end
  end
end
