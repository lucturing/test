module Mutations
  module Admin
    class AdminEditCard < BaseMutation
      description 'Edit a card the current user owns'

      argument :id, ID, required: true
      argument :status,
               Types::Enum::CardStatusType,
               required: true,
               description: 'The status to update the card to.'

      argument :reason,
               Types::Enum::CardTerminationReasonType,
               required: false,
               description: 'The reason a card is being terminated'

      argument :issue_new_card,
               Boolean,
               required: false,
               description:
                 'Whether a new card should be issued to replace the terminated one. Defaults to true'

      field :card, Types::CardType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, status:, reason: nil, issue_new_card: false)
        unless current_admin
          return(
            OpenStruct.new(
              card: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        card = Card.find_by(id: id)

        unless card
          return(
            OpenStruct.new(
              card: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if card.bank_client == Vault::Client::TP_MISER_KEY
          return(
            OpenStruct.new(
              card: nil,
              errors: [
                error_response(
                  'id',
                  'That card cannot be edited this way. Please call the number on the back of the card.'
                )
              ]
            )
          )
        end

        if status && !status.in?(Card::USER_EDITABLE_STATUS_CODES)
          return(
            OpenStruct.new(
              card: card,
              errors: [
                error_response(
                  'status',
                  "You can't change a card's status to #{status}"
                )
              ]
            )
          )
        end

        if status == 'terminated' && !reason.to_s.in?(Card::TERMINATION_REASONS)
          return(
            OpenStruct.new(
              card: card,
              errors: [
                error_response(
                  'status',
                  "You can't cancel a card without a valid reason."
                )
              ]
            )
          )
        end

        user = User.find_by(id: card.user_id)

        updater = Cards::Updater.new(card: card, user: user)

        if status && status == 'terminated'
          updater.terminate(reason: reason, issue_new_card: issue_new_card)
        elsif status
          updater.update_status(new_status: status)
        end

        if updater.errors.present?
          return(
            OpenStruct.new(
              card: card.reload,
              errors:
                updater.errors.map do |err|
                  error_response(err.keys[0].to_s, err.values[0])
                end
            )
          )
        else
          card_action =
            if status == 'terminated' || status == 'suspended'
              status
            elsif status == 'active'
              'reactivated'
            end

          message = "#{current_admin.first_name} #{card_action} a card"
          SystemLog.create(
            creator: current_admin,
            context: 'admin_action',
            event: 'admin_edit_card',
            object: card.account,
            message: message,
            data: {
              card_id: card.id
            }
          )
          OpenStruct.new(card: card.reload, errors: [])
        end
      end
    end
  end
end
