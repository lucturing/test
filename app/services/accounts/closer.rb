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
        closure_initiated_by: initiated_by
      )
      if account.bank_client == 'fbo'
        archive_transfers_and_bills
        request_closure_from_tp
      end
      if by.is_a?(User)
        account.users.map do |user|
          AccountMailer.close_account(user: user, account: account).deliver
        end
      end
    end

    def mark_closed
      return true if account.closed?
      archive_transfers_and_bills

      unless account.team&.archived_at
        account.team&.update(archived_at: Time.current, archiver: by)
      end

      account.update(closed_at: Time.now.utc, closer: by)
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
      end
    end

    def request_closure_from_tp
      names = account.users.map(&:full_name)
      emails = account.users.map(&:email)
      subject =
        "#{names} | Jarvis Conversation #{conversation_id} | Account Close Request"

      body =
        "Request: Zero Balance Account Closure
        \nNames on account: #{names.to_sentence}
        \nEmails on account: #{emails.to_sentence}
        \nAccount number: #{account.account_number}
        #{account.tp_id}
        "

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
