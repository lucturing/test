module Transfers
  module ProcessingHelpers
    module Counterparty
      extend ActiveSupport::Concern

      included do
        DEFAULT_CANCEL_MESSAGE =
          'The linked accounts is not yet enrolled for transfers. Please try again after verification.'

        delegate :plaid?, :plaid_verification_status, to: :counterparty

        def validate_counterparty_balance
          return unless transfer.from_type == 'Counterparty'
          if Transfers::BalanceChecker.new(transfer: transfer).should_cancel?
            msg =
              "#{from.nickname} has insufficient funds to transfer into Zeta"

            cancel!(msg: msg, cancelation_code: Transfer::NSF_FAILED_CODE)
            raise Transfers::ProcessingError.new(msg)
          end
        end

        def validate_counterparty
          return if counterparty && counterparty_token.present?

          # trigger an ID update async
          Counterparties::IdentityUpdaterJob.perform_later(id: counterparty.id)

          if plaid?
            process_plaid_verification
          else
            cancel!(msg: DEFAULT_CANCEL_MESSAGE, will_retry: false)
            raise Transfers::ProcessingError.new(msg)
          end
        end

        def process_plaid_verification
          if plaid_verification_status == 'pending_automatic_verification'
            unless inline_enrollment
              cancel!(
                msg: DEFAULT_CANCEL_MESSAGE,
                cancelation_code: Transfer::PLAID_AUTO_VERIF_FAILED_CODE
              )
              raise Transfers::ProcessingError.new(
                      Transfer::PLAID_AUTO_VERIF_FAILED_CODE
                    )
            end
          elsif plaid_verification_status == 'pending_manual_verification'
            cancel!(
              msg:
                'You must manually verify the microdeposits to your linked account before funds can be transferred.',
              cancelation_code: Transfer::PLAID_MANUAL_VERIF_FAILED_CODE
            )
            raise Transfers::ProcessingError.new(
                    Transfer::PLAID_MANUAL_VERIF_FAILED_CODE
                  )
          elsif plaid_verification_status == 'manually_verified'
            unless inline_enrollment
              cancel!(
                msg: DEFAULT_CANCEL_MESSAGE,
                cancelation_code: Transfer::PLAID_VERIFIED_BUT_CANCELED_CODE
              )
              raise Transfers::ProcessingError.new(
                      Transfer::PLAID_VERIFIED_BUT_CANCELED_CODE
                    )
            end
          elsif plaid_verification_status == 'verified'
            unless inline_enrollment
              cancel!(
                msg: DEFAULT_CANCEL_MESSAGE,
                cancelation_code: Transfer::PLAID_VERIFIED_BUT_CANCELED_CODE
              )
              raise Transfers::ProcessingError.new(
                      Transfer::PLAID_VERIFIED_BUT_CANCELED_CODE
                    )
            end
          else
            cancel!(
              msg: DEFAULT_CANCEL_MESSAGE,
              cancelation_code: Transfer::PLAID_VERIF_UNKNOWN_FAILED
            )
            raise Transfers::ProcessingError.new(
                    Transfer::PLAID_VERIF_UNKNOWN_FAILED
                  )
          end
        end

        def inline_enrollment
          Counterparties::AchUpdater.new(counterparty: counterparty).process
          counterparty.reload
          counterparty
            .external_key_for(client: account.bank_client)
            &.token
            .present?
        end
      end
    end
  end
end
