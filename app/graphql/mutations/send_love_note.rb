module Mutations
  class SendLoveNote < BaseMutation
    description 'Subscribe an email to sent with love for digital delivery'

    argument :email, String, required: true
    argument :card_type, Types::Enum::SentWithLoveCardType, required: true
    argument :note, String, required: true

    field :ok, Boolean, null: false
    field :errors, [Types::ErrorType], null: true

    def resolve(email:, card_type:, note:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('currentUser', 'must be signed in')]
          )
        )
      end

      unless email.present? && email.include?('@')
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('email', 'must be valid')]
          )
        )
      end

      unless note.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('note', 'must be present')]
          )
        )
      end

      log_event(
        name: 'love-note-sent',
        data: {
          email: email,
          card: card_type
        },
        source: self.class.name
      )

      ::Hive::Client.new.send_with_love(
        email: email,
        card_type: card_type,
        note:, note
        sender_name: current_user.first_name, 
        sender_email: current_user.email
      )
      current_user.update(sent_love_note_at: Time.now.utc)

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
