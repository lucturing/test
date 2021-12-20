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
      possible_close_date: nil,
      closure_reason:,
      initiated_by: nil
    )
      return true if account.close_requested_at?
      account.update(
        close_requester: by,
        close_requested_at: Time.current,
        possible_close_date: possible_close_date,
        closure_reason: closure_reason,
        closure_initiated_by: initiated_by,
        account_number_archive: account.account_number,
        routing_number_archive: account.routing_number
      )
      if account.miser?
        request_closure_from_lcb
        account.users.map do |user|
          Alert.create(
            user: user,
            event: 'fbo_closure',
            title: 'Your upgrade is complete ✅',
            subtitle:
              "Your old account is now closed. We're excited to share new features with you as we continue to support Team #{user.teams.order(:created_at).last&.name}"
          )
        end
      else
        archive_transfers_and_bills
        request_closure_from_tp

        if by.is_a?(User)
          account.users.map do |user|
            AccountMailer.close_account(user: user, account: account).deliver
          end
        end
      end

      account.users.map do |user|
        last_team_id = user.accounts.open.fbo.last&.team&.id
        if last_team_id
          user.preferences['defaultTeamId'] = last_team_id.to_s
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

      update_params = { closed_at: Time.now.utc, closer: by }
      update_params[:status] = 'closed' if account.fbo?

      account.update(update_params)

      Accounts::MonthRollover.new(account: account).record_account_closure

      # At this point, all miser accounts would have needed to go through opt-in.
      # If they havent and theyre being closed, that means theyre one of two migration paths -
      # either completed or not.
      if account.miser?
        account.users.map do |user|
          close_type =
            account.migrated_to.present? ? 'migrated' : 'not-migrated'
          FboOptInMailer.account_closed(
            close_type: close_type,
            user: user,
            closed_account: account,
            fbo_account: account.migrated_to
          ).deliver
        end
      end

      initial_user = account.users.order(:created_at).first
      if initial_user
        Analytics::Branch.track_custom(
          global_id: initial_user.global_id,
          event: 'Closed_Account',
          ip:
            initial_user
              .analytics_events
              .where.not(ip_address: nil)
              .last
              &.ip_address
        )
        Analytics::Facebook.new.log_event(
          event_name: 'Closed_Account',
          user: initial_user
        )
        Analytics::Ga.new.log_event(
          event_name: 'Closed_Account',
          user: initial_user
        )
      end
    end

    def archive_transfers_and_bills
      RecurringTransfer
        .active
        .where(account: account)
        .map do |rt|
          RecurringTransfers::Destroyer.new(
            recurring_transfer: rt,
            user: rt.creator
          ).process
        end
      Transfer
        .unprocessed
        .where(account: account)
        .map { |xfer| xfer.cancel!(by_user: true) }
      Bill
        .where(account: account)
        .not_deleted
        .map do |bill|
          Bills::Destroyer.new(bill: bill, user: bill.creator).process
        end
      BillPayment
        .where('send_date >= ?', Date.current)
        .where(account: account)
        .map { |bp| bp.mark_canceled(canceler: bp.creator) }
    end

    def request_closure_from_tp
      unless conversation_id.present?
        Raven.capture_message(
          "No conversation_id found, aborting account closure request for account ##{account.id}"
        )
      end

      names = account.users.map(&:full_name).to_sentence
      emails = account.users.map(&:email).to_sentence
      subject = "#{names} | Account Close Request | Zeta ID ##{conversation_id}"

      body =
        "Request: Zero Balance Account Closure
        \nNames on account: #{names}
        \nEmails on account: #{emails}
        \nAccount number: #{account.account_number}
        \n#{account.tp_id}
        \n\nThis message was automated from Zeta. | Zeta ID ##{conversation_id}"

      CxEmail.create(
        to: CxEmail::TREASURY_CX_TO,
        from: CxEmail::DEFAULT_FROM,
        subject: subject,
        content: body,
        context: 'tp',
        conversation_id: conversation_id,
        sender: cx_admin,
        direction: 'outbound'
      ).deliver
    end

    def request_closure_from_lcb
      account.vault_client.account_api.request_close(id: account.tp_id)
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
