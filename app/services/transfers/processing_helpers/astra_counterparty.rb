module Transfers
  module ProcessingHelpers
    module AstraCounterparty
      extend ActiveSupport::Concern
      include ApplicationHelper

      included do
        def default_cancel_message
          'Your linked card cannot be used for a transfer currently. Please contact your concierge for help.'
        end

        def validate_counterparty
          return unless counterparty.astra_status != Astra::Utils::ACTIVE_CARD_STATUS

          cancel!(msg: default_cancel_message)
          raise Transfers::ProcessingError, default_cancel_message
        end

        def validate_counterparty_blacklist
          return unless counterparty.blacklisted?

          cancel!(
            msg: 'There was a problem with your linked card',
            cancelation_code: Transfer::COUNTERPARTY_BLACKLISTED_CODE
          )
          raise Transfers::ProcessingError, 'Counterparty Blacklisted'
        end

        def validate_amount_and_limit
          if !limit_checker.insufficient_funds? && limit_checker.errors.present?
            msg =
              "This transfer will exceed your limit on #{limit_check_date.strftime('%B %-d')}."
            cancel!(msg:)
            raise Transfers::ProcessingError, msg
          end

          return unless transfer.astra_transfer_type == Transfer::ASTRA_ACH_CREDIT_CODE

          fee_amount =
            InternalAdjustments::ChargeCreator.new(source: transfer)
                                              .chargable_amount
          return unless amount_in_cents + fee_amount > from_balance_in_cents

          msg =
            "#{from.nickname} balance is #{
                  cents_to_dollars_string(from_balance_in_cents)
                }, and not enough for this transfer and its fee."
          cancel!(msg:)
          raise Transfers::ProcessingError, msg
        end

        def limit_checker
          @limit_checker ||=
            Limits::Checker.new(
              from:,
              to:,
              limit_type:,
              amount_in_cents:,
              obj_id_being_edited: transfer.id,
              date: Date.today,
              process_now: true # its currently in processing
            )
        end

        def from_balance_in_cents
          @from_balance_in_cents ||=
            if from.is_a?(Account)
              bal_presenter = Accounts::BalancePresenter.new(account: from)
              if transfer.include_full_available_account_balance
                bal_presenter.balance
              else
                bal_presenter.available_checking_balance
              end
            elsif from.is_a?(Subaccount)
              from.balance_in_cents
            else
              0
            end
        end
      end
    end
  end
end
