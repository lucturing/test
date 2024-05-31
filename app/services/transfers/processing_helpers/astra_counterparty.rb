module Transfers
  module ProcessingHelpers
    module AstraCounterparty
      extend ActiveSupport::Concern
      include ApplicationHelper

      included do
        DEFAULT_CANCEL_MESSAGE =
          'Your linked card cannot be used for a transfer currently. Please contact your concierge for help.'

        def validate_counterparty
          if counterparty.astra_status != Astra::Utils::ACTIVE_CARD_STATUS
            cancel!(msg: DEFAULT_CANCEL_MESSAGE)
            raise Transfers::ProcessingError.new(DEFAULT_CANCEL_MESSAGE)
          end
        end

        def validate_counterparty_blacklist
          if counterparty.blacklisted?
            cancel!(
              msg: 'There was a problem with your linked card',
              cancelation_code: Transfer::COUNTERPARTY_BLACKLISTED_CODE
            )
            raise Transfers::ProcessingError.new('Counterparty Blacklisted')
          end
        end

        def validate_amount_and_limit
          if !limit_checker.insufficient_funds? && limit_checker.errors.present?
            msg =
              "This transfer will exceed your limit on #{limit_check_date.strftime('%B %-d')}."
            cancel!(msg: msg)
            raise Transfers::ProcessingError.new(msg)
          end

          if transfer.astra_transfer_type == Transfer::ASTRA_ACH_CREDIT_CODE
            fee_amount =
              InternalAdjustments::ChargeCreator.new(source: transfer)
                .chargable_amount
            if amount_in_cents + fee_amount > from_balance_in_cents
              msg =
                "#{from.nickname} balance is #{
                  cents_to_dollars_string(from_balance_in_cents)
                }, and not enough for this transfer and its fee."
              cancel!(msg: msg)
              raise Transfers::ProcessingError.new(msg)
            end
          end
        end

        def limit_checker
          @limit_checker ||=
            Limits::Checker.new(
              from: from,
              to: to,
              limit_type: limit_type,
              amount_in_cents: amount_in_cents,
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
