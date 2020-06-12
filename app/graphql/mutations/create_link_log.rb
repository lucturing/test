module Mutations
  class CreateLinkLog < BaseMutation
    description 'Logs activity from Plaid Link'

    argument :metadata_json, String, required: true
    argument :source, String, required: false, default_value: 'web'

    field :ok, Boolean, null: false

    def resolve(metadata_json:, source:)
      return OpenStruct.new(ok: false) unless current_user

      begin
        parsed_metadata = JSON.parse(metadata_json).with_indifferent_access
        LinkLog.create(
          user_id: current_user.id, data: parsed_metadata, source: source
        )
        OpenStruct.new(ok: true)
      rescue StandardError
        OpenStruct.new(ok: false)
      end
    end
  end
end
