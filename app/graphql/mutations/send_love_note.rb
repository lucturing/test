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
            ok: false, errors: [error_response('email', 'must be valid')]
          )
        )
      end

      unless note.present?
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('note', 'must be present')]
          )
        )
      end

      card =
        {
          avocado: "You're the avocado to my toast",
          kanye: 'I love you more than Kanye loves Kanye',
          cart: "I'd like to add you to my cart",
          gluten: "I'd eat gluten for you",
          swipe: 'Thanks for swiping right'
        }[
          card_type.to_sym
        ]

      Lists::Mailchimp.new.subscribe(
        email: email,
        list: :sent_with_love,
        merge_fields: {
          'FNAME' => current_user.first_name,
          'CARD' => card,
          'DELIVERY' => 'Digital via email',
          'NOTE' => note,
          'SEMAIL' => current_user.email
        }
      )

      current_user.update(sent_love_note_at: Time.now.utc)

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
