module Accounts
  class Closer
    attr_reader :account, :by, :conversation_id, :cx_admin

    def initialize(account:, by:, conversation_id: nil, cx_admin: nil)
      @account = account
      @by = by
      @conversation_id = conversation_id
      @cx_admin = cx_admin
    end

    def mark_pending_closure(
      closure_reason:,
      initiated_by:,
      possible_close_date: nil
    )
      return true if account.close_requested_at?

      account.updated_balance_data
      account.reload
      account.current_balance_in_cents_at_close = account.last_current_balance

      if account.last_current_balance < 0
        charge_off_adjustment =
          Accounts::ChargeOff::Creator.new(account:).create_charge_off
      end

      account.update(
        close_requester: by,
        close_requested_at: Time.current,
        possible_close_date:,
        closure_reason:,
        closure_initiated_by: initiated_by,
        account_number_archive: account.account_number,
        routing_number_archive: account.routing_number
      )

      archive_transfers_and_bills
      cancel_subscriptions

      account.vault_client.account_api.request_close(account:)
      Accounts::CloseVerifierJob
        .set(wait_until: 5.minutes.from_now)
        .perform_later(id: account.id)

      account.users.map do |user|
        if initiated_by == 'sunset'
          AccountMailer.close_account(user:, account:).deliver
        end
      end
      #   elsif by.is_a?(User) &&
      #         initiated_by.in?(['user requested',
      #                           'piermont requested',
      #                           'fraud'])
      #     AccountMailer.close_account(user:, account:).deliver
      #   elsif by.is_a?(Admin) &&
      #         initiated_by.in?(['charge off', 'fraud with charge off'])
      #     AccountMailer.charge_off(
      #       user:,
      #       possible_close_date:
      #     ).deliver
      #   elsif by.is_a?(Admin) && initiated_by == 'inactive account'
      #     AccountMailer.close_inactive_account(user:, account:)
      #                  .deliver
      #   end
      # end

      Invitation
        .where(account:)
        .not_expired
        .not_deleted
        .not_full_claimed
        .map do |invite|
          invite.update(deleted_at: Time.current)
          # InvitationMailer.additional_account_closed_notifier(invite).deliver
        end

      # if this account is being closed for fraud, we need to find any invitations
      # sent to owners on this account, delete them, and notify those invitation
      # account owners that the invitation is rejected.
      if initiated_by.in?(['charge off', 'fraud with charge off', 'fraud'])
        account.users.map do |user|
          Invitation
            .where(existing_user: user)
            .not_expired
            .not_deleted
            .not_full_claimed
            .map do |i2|
              i2.update(deleted_at: Time.current)
              next unless i2.account && i2.account.open?

              i2
                .account
                .users
                .map do |u2|
                  ActivityEvent.create(
                    user: u2,
                    event:
                      Activity::AdditionalOwners::InviteArchivedDueToFraud::EVENT,
                    meta: {
                      id: i2.id,
                      fraud_account_id: account.id,
                      async: true
                    }
                  )
                end
            end
        end
      end

      account.users.map do |user|
        default_team_id = user.accounts.open.fbo.first&.team&.id
        if default_team_id
          user.preferences['defaultTeamId'] = default_team_id.to_s
          user.save
        end
      end
    end

    def mark_closed
      return true if account.closed?

      archive_transfers_and_bills

      unless account.team&.archived_at
        account.team&.update(archived_at: Time.current, archiver: by)
      end

      account.update(
        closed_at: account.closed_at || Time.current,
        closer: by,
        status: 'closed'
      )

      Accounts::MonthRollover.new(account:).record_account_closure

      initial_user = account.users.order(:created_at).first
      if initial_user
        Analytics::Tracker.track_account_closed(user: initial_user)
      end
      account.users.map do |user|
        Users::AccountClosedHandler.new(user:).process
      end
    end

    def cancel_subscriptions
      Subscription
        .where(billing_account: account)
        .active
        .map do |subscription|
          Subscriptions::Canceler
            .new(
              subscription:,
              canceler: Admin.system_account,
              code: Subscription::BILLING_ACCOUNT_CLOSED_CODE
            )
            .process(revoke_features_immediately: true)
        end
    end

    def archive_transfers_and_bills
      RecurringTransfer
        .active
        .where(account:)
        .map do |rt|
          RecurringTransfers::Destroyer.new(
            recurring_transfer: rt,
            user: rt.creator
          ).process
        end
      Transfer
        .unprocessed
        .where(account:)
        .map { |xfer| xfer.cancel!(by_user: true) }
      Bill
        .where(account:)
        .not_deleted
        .map do |bill|
          Bills::Destroyer.new(bill:, user: bill.creator).process
        end
      BillPayment
        .where('due_date > ?', Date.current)
        .where(account:)
        .map { |bp| bp.mark_canceled(canceler: bp.creator) }
    end

    def reverse_closure
      account.update(
        close_requester: nil,
        close_requested_at: nil,
        possible_close_date: nil,
        closure_reason: nil,
        closed_at: nil,
        closer: nil
      )
    end
  end
end
