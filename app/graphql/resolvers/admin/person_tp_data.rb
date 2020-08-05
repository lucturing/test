module Resolvers
  module Admin
    class PersonTpData < BaseResolver
      argument :tp_person_id, String, required: true

      type Types::PersonTpDataType, null: true

      def resolve(tp_person_id:)
        unless current_admin
          return(
            OpenStruct.new(
              id: nil,
              tp_online: Treasury::UptimeDetector.online?,
              tp_data: {}.to_json
            )
          )
        end

        user = User.find_by(tp_person_id: tp_person_id)
        if user
          OpenStruct.new(
            id: user.id,
            tp_online: Treasury::UptimeDetector.online?,
            tp_data:
              Treasury::Person.new.retrieve(id: user.tp_person_id).to_json
          )
        else
          OpenStruct.new(
            id: nil,
            tp_online: Treasury::UptimeDetector.online?,
            tp_data: {}.to_json
          )
        end
      end
    end
  end
end
