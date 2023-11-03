module Accounts
  class IssueCheckForClosing
    attr_reader :account,
                :errors,
                :transfer,
                :counterparty_creator,
                :counterparty

    def initialize(account:)
      @account = account
      @errors = []
    end

    def process
      was_locked = account.tp_data.locked

      # Unlock account at bank level if locked
      if was_locked
        puts 'MUST UNLOCK FIRST'
        Accounts::Locker.new(account: account).request_bank_unlock
      end

      while account.tp_data(force_refresh: true).locked
        puts 'Checking unlock'
        sleep(1)
      end

      create_counterparty
      unless counterparty&.persisted?
        raise Exception.new(
                "Check counterparty could not be created: #{counterparty_creator.errors.full_messages}"
              )
      end

      create_transfer

      # Process transfer
      if transfer.persisted?
        Transfers::Processor
          .new(transfer: transfer)
          .process(skip_pending_closure_check: true)
      else
        raise Exception.new(
                "Transfer could not be created: #{transfer.errors.full_messages}"
              )
      end

      ### YOU NEED TO WAIT A FEW HERE FOR THE TRANFER TO PROCESS AND BALANCE TO UPDATE
      while account.tp_data(force_refresh: true).available_balance != '0.00'
        puts 'Checking balance'
        sleep(1)
      end

      # Relock the account if it was locked
      if was_locked
        Accounts::Locker
          .new(account: account)
          .request_bank_lock(reason: 'identity_of_customer_being_investigated')
        while !account.tp_data(force_refresh: true).locked
          puts 'Checking relock'
          sleep(1)
        end
      end
    end

    def create_transfer
      # Create on-demand transfer
      @transfer =
        Transfer.create(
          from: account,
          to: counterparty,
          creator: Admin.kevin,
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
