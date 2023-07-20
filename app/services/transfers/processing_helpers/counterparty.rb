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
          transfer.update(
            from_balance_in_cents_at_processing: from&.last_current_balance
          )
          if Transfers::BalanceChecker.new(transfer: transfer).should_cancel?
            msg =
              "#{from.nickname} has insufficient funds to transfer into Zeta"

            cancel!(msg: msg, cancelation_code: Transfer::NSF_FAILED_CODE)
            raise Transfers::ProcessingError.new(msg)
          end
        end

        def validate_counterparty
          return if counterparty && counterparty_token.present?

          if plaid?
            process_plaid_verification
          else
            cancel!(msg: DEFAULT_CANCEL_MESSAGE)
            raise Transfers::ProcessingError.new(
                    'The linked account has not been able to register for transfers as some data is missing. Please contact your concierge for help.'
                  )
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

        def validate_high_risk_counterparty
          return if ENV['DISABLE_CP_RISK_GATE'] == 'true'
          unless counterparty.high_risk? && transfer.from_type == 'Counterparty'
            return
          end

          # ACH pulls are disallowed for microdeposit counterparties
          if counterparty.plaid_institution_id.nil?
            cancel!(
              msg:
                'Linked account is not fully supported by the Plaid network. To transfer into Zeta log in to the other institution to create the transfer.',
              cancelation_code: Transfer::PLAID_VERIF_UNKNOWN_FAILED
            )
            raise Transfers::ProcessingError.new(
                    Transfer::PLAID_VERIF_UNKNOWN_FAILED
                  )
          end

          if transfer.amount_in_cents > Transfer::HIGH_RISK_ACH_LIMIT_IN_CENTS
            cancel!(
              msg: 'This transfer will exceed your limit.',
              cancelation_code: Transfer::LIMIT_EXCEEDED_CODE
            )
            raise Transfers::ProcessingError.new(Transfer::LIMIT_EXCEEDED_CODE)
          end

          # no transfers can exist in pending, hold, or sent status
          # between this day of processing back to the 'safety range'
          good_funds_date =
            BankingDaysFrom.new(
              from: Date.today,
              days_to_add: Counterparties::RiskUpdater::XFER_DAYS_AGO,
              historical: true
            ).calculate

          # find any transfers in hold, sent or pending status that are
          # within the safety exclusion range based on the latest date
          # that is used to determine the range - tx appeared date followed by
          # completion estimate, and processed at as a fallback.
          high_risk_xfers =
            Transfer
              .where(from: counterparty.creator.counterparties.high_risk)
              .where(process_on: 1.month.ago..Date.today)
              .where.not(
                status: [
                  Transfer::CANCELED_STATUS,
                  Transfer::ERRORED_STATUS,
                  Transfer::RETURNED_STATUS
                ]
              )
              .select do |xfer|
                d = [
                  xfer.transaction_appeared_at&.to_date,
                  xfer.completion_estimate&.to_date,
                  xfer.processed_at&.to_date
                ].compact.max
                d >= good_funds_date
              end
          high_risk_sum = high_risk_xfers.sum(&:amount_in_cents)

          if high_risk_sum > Transfer::HIGH_RISK_ACH_LIMIT_IN_CENTS
            cancel!(
              msg:
                "Sorry, your linked #{counterparty.nickname || ''} account cannot be used to transfer funds at this time. Please contact your concierge for more information.",
              cancelation_code: Transfer::HIGH_RISK_RANGE_LIMIT_CODE
            )
            raise Transfers::ProcessingError.new(
                    Transfer::HIGH_RISK_RANGE_LIMIT_CODE
                  )
          end
        end
      end
    end
  end
end
