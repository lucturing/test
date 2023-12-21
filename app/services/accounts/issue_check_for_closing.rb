module Accounts
  class IssueCheckForClosing
    class Error < StandardError
    end
    attr_reader :account,
                :by,
                :force_unlock,
                :errors,
                :transfer,
                :counterparty_creator,
                :counterparty

    def initialize(account:, by: Admin.system_account, force_unlock: false)
      @account = account
      @by = by
      @force_unlock = force_unlock
      @errors = []
    end

    def process
      was_locked = account.tp_data.locked

      if was_locked && force_unlock
        Accounts::Locker.new(account: account).request_bank_unlock
        count = 0
        while account.tp_data(force_refresh: true).locked && count < 10
          sleep(1)
          count += 1
        end
        if account.tp_data(force_refresh: true).locked
          raise Error, 'Account unlock timed out.'
        end
      elsif was_locked && !force_unlock
        raise Error, 'Account must be unlocked first.'
      end

      create_counterparty
      unless counterparty&.persisted?
        raise Error,
              "Check counterparty could not be created: #{counterparty_creator.errors.map { |e| "#{e.keys.first}: #{e.values.first}" }.join(', ')}"
      end

      create_transfer

      # Process transfer
      if transfer.persisted?
        begin
          Transfers::Processor
            .new(transfer: transfer)
            .process(skip_pending_closure_check: true, raise_errors: true)
        rescue FailedTransferError,
               InsufficientGoalFundsError,
               Transfers::ProcessingError,
               Transfers::AlreadyProcessedError,
               Transfers::WillRetryProcessingError => e
          raise Error, "Check could not be processed: #{e.message}"
        end
      else
        raise Error,
              "Check could not be created: #{transfer.errors.full_messages}"
      end

      ### YOU NEED TO WAIT A FEW HERE FOR THE TRANSFER TO PROCESS AND BALANCE TO UPDATE
      count = 0
      while account.tp_data(force_refresh: true).available_balance.to_f !=
              0.0 && count < 10
        sleep(1)
        count += 1
      end

      if account.tp_data(force_refresh: true).available_balance.to_f != 0.0
        raise Error,
              "Account balance has not yet updated after check issue (currently $#{account.tp_data(force_refresh: true).available_balance}). Check transfer status."
      end

      # Relock the account if it was locked
      if was_locked
        Accounts::Locker
          .new(account: account)
          .request_bank_lock(reason: 'identity_of_customer_being_investigated')
        count = 0
        while !account.tp_data(force_refresh: true).locked && count < 10
          sleep(1)
          count += 1
        end
        if !account.tp_data(force_refresh: true).locked
          raise Error, 'Account re-lock timed out after check issue.'
        end
      end
    end

    def create_transfer
      # Create on-demand transfer
      @transfer =
        Transfer.create(
          from: account,
          to: counterparty,
          creator: by,
          amount_in_cents: account.last_available_balance,
          service: 'on-demand',
          context: 'paysomeone',
          provider: 'check_issue',
          process_on: Date.today,
          bypass_account_locked: true,
          skip_notifications: true
        )
    end

    def create_counterparty
      # create counterparty for mail a check recipient from mailing address
      @counterparty_creator =
        Counterparties::ManualCreator.new(
          user: user,
          params: {
            payment_method: 'check',
            name: user.name,
            context: 'paysomeone',
            account_address: {
              street_line_1: user.profile.mailing_street_address_1,
              street_line_2: user.profile.mailing_street_address_2,
              city: user.profile.mailing_city,
              state: user.profile.mailing_state,
              postal_code: user.profile.mailing_zipcode
            }
          }
        )
      @counterparty_creator.process
      @counterparty = @counterparty_creator.counterparty
    end

    def user
      account.users.first
    end
  end
end
