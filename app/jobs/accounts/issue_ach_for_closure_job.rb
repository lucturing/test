module Accounts
  class IssueAchForClosureJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account = Account.find_by(id:)
      raise Exception, 'INELIGIBLE FOR SUNSET' if account.sunset_at.present?

      cp = account.get_best_counterparty_for_sunset_closure
      raise Exception, 'could not find counterparty' if cp.blank?

      # Unlock account at bank level if locked
      was_locked = account.tp_data.locked
      Accounts::Locker.new(account:).request_bank_unlock if was_locked

      sleep(1) while account.tp_data(force_refresh: true).locked

      account.update(sunset_at: Time.current, sunset_method: 'ach')

      # Create transfer
      xfer =
        Transfer.create(
          from: account,
          to: cp,
          creator: Admin.system_account,
          amount_in_cents: account.last_available_balance,
          service: 'standard',
          context: 'transfer',
          provider: 'ach',
          process_on: Date.today,
          bypass_account_locked: true,
          skip_notifications: true
        )

      # Process transfer
      if xfer.persisted?
        Transfers::Processor
          .new(transfer: xfer)
          .process(skip_pending_closure_check: true)
      end

      da = Transfers::DigestAssigner.new(transfer: xfer)
      da.transfer_digest.update(
        obj_ids: (da.transfer_digest.obj_ids + [xfer.id]).uniq
      )

      Accounts::Locker.new(account:,
                           lock_type: 'hard',
                           reason: 'sunset').lock
    end
  end
end
