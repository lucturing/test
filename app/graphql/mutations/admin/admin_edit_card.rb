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
      argument :fee_override_reason,
               String,
               required: false,
               description:
                 'If theres a CX reason that we want to force override any fees'
      argument :admin_freeze,
               Types::Enum::CardAdminFreezeType,
               required: false,
               description:
                 'If "frozen", suspends the card and prevents the end user from modifying its status. "unfrozen" releases the suspension and lock.'

      field :card, Types::AdminCardType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        status:,
        reason: nil,
        issue_new_card: false,
        fee_override_reason: nil,
        admin_freeze: nil
      )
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
        freezer = ::Cards::AdminFreeze.new(card: card, admin: current_admin)
        case admin_freeze
        when 'frozen'
          freezer.apply
        when 'unfrozen'
          freezer.defrost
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
                  "You can't terminate a card without a valid reason."
                )
              ]
            )
          )
        end

        updater =
          Cards::Updater.new(card: card, user: card.user, admin: current_admin)

        if admin_freeze.blank? && status && status == 'terminated'
          updater =
            Cards::Terminator.new(
              card: card,
              issue_new_card: issue_new_card,
              reason: reason,
              override_fees: fee_override_reason.present?,
              fee_override_reason: fee_override_reason
            )
          updater.process
        elsif admin_freeze.blank? && status
          updater.update_status(new_status: status)
        end

        if admin_freeze.present?
          OpenStruct.new(
            card: card.reload,
            errors:
              freezer.errors.map do |e|
                error_response(e.keys[0].to_s, e.values[0])
              end
          )
        elsif updater.errors.present?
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
            source: card.account,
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
