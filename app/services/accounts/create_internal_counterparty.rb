module Accounts
  class CreateInternalCounterparty
    attr_reader :account
    def initialize(account:)
      @account = account
    end

    def create
      return log_blank_error(:account) unless account.persisted?
      return true if account.internal_counterparty
      unless account.primary_user&.persisted?
        reschedule_creation

        # TODO: move alerting to job as this happens frequently
        return # log_blank_error(:primary_user)
      end
      begin
        creator.process
      rescue ActiveRecord::RecordNotUnique
        # it already exists
        return true
      end
      if creator.errors.present?
        log_creator_errors
        reschedule_creation
      end
    end

    private

    def reschedule_creation
      Accounts::CreateInternalCounterpartyJob
        .set(wait_until: 2.minutes.from_now)
        .perform_later(id: account.id)
      true
    end

    def creator
      @creator ||=
        Counterparties::ManualCreator.new(
          params:
            OpenStruct.new(
              account_id: account.id,
              payment_method: 'ach',
              account_number: account.account_number,
              account_type: account.tp_type,
              context: Counterparty.contexts[:internal],
              name: account.name || account.tp_data.name,
              routing_number: routing_number,
              bank_name: account.bank.name
            ),
          user: account.primary_user
        )
    end

    def routing_number
      # Workaround for a flaw in Piermont's staging data (they send us all 0's
      # for routing numbers, which are, surprise, not valid or accepted by TP)
      if ENV['SERVER_ENV'] == 'production'
        account.routing_number
      elsif account.routing_number.match? /^00+0$/
        '021000021'
      else
        account.routing_number
      end
    end

    def log_blank_error(entity)
      ErrorLog.create(
        source: account,
        message: 'Internal Counterparty registration encountered errors',
        location: "#{self.class}#create",
        data: {
          errors:
            "Cannot create internal counterparty before #{entity} is persisted"
        }
      )
    end

    def log_creator_errors
      ErrorLog.create(
        source: account,
        no_notify: true, # we'll get notified if/when the job dies
        message: 'Internal Counterparty registration encountered errors',
        location: "#{self.class}#create",
        data: {
          errors: creator.errors
        }
      )
    end
  end
end
