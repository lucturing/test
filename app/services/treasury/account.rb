module Treasury
  class Account < Base
    RESOURCE = '/account'
    attr_accessor :account

    def initialize(account: nil)
      @account = account
    end

    def full_response
      client.get(resource: "#{RESOURCE}/#{account.tp_id}")
    end

    def retrieve
      return OpenStruct.new if account.demo?
      response = full_response

      if response.success?
        response.data
      else
        # retry one more time

        if Treasury::UptimeDetector.online? &&
             ENV['SERVER_ENV'].in?(%w[test production])
          sleep(2)
          response = full_response

          if response.success?
            return response.data
          else
            if account.updated_at < 6.hours.ago
              Raven.capture_message(
                "Account #{account.tp_id} could not be retrieved from TP",
                extra: { account_id: account.id }
              )
            end
          end
        end
        return OpenStruct.new
      end
    end

    def update(id:)
      account = Account.find_by(tp_id: id)
      data = Account.new(account: OpenStruct.new(tp_id: account.tp_id)).retrieve
      update_params = params_from_data(data.to_h)

      previous_lock_status = account.tp_locked ? 'locked' : 'unlocked'
      new_lock_status = update_params.tp_locked ? 'locked' : 'unlocked'

      account.update(update_params)

      if previous_lock_status == 'unlocked' && new_lock_status == 'locked'
        Accounts::Locker.new(account: account).lock
      elsif previous_lock_status == 'locked' && new_lock_status == 'unlocked'
        Accounts::Locker.new(account: account).unlock unless id == 149
      end

      account
    end

    def create_from_id(id:, account_application:)
      data =
        Account.new(
          account: OpenStruct.new(tp_id: id, updated_at: Time.now.utc)
        ).retrieve
      d =
        params_from_data(data.to_h).merge(
          account_application_id: account_application.id
        )

      # bomb out if the account already exists
      return nil if ::Account.find_by(tp_id: d[:tp_id])

      begin
        @account = ::Account.create(d)
      rescue ActiveRecord::RecordNotUnique # its already in flight
        return nil
      end
      account_application.users.map do |user|
        account.account_ownerships.create(user: user)
      end
      account_application.update(status: 'approved')
      HiddenTemple::Account.new(account: account).upsert
      account.users.pluck(:user_id).map do |user_id|
        Users::OwnerSyncJob.perform_later(
          account_id: account.id, user_id: user_id
        )
      end
      account
    end

    def params_from_data(data)
      d = OpenStruct.new(data)
      params = {
        tp_id: d.id,
        mask: d.account_number.to_s.split('').last(4).join(''),
        last_available_balance: d.available_balance || 0,
        name: d.name,
        tp_funded: d.funded,
        tp_locked: d.locked,
        tp_type: d.account_type,
        status: d.status
      }
      if d.funded && !account.initially_funded_at
        params[:initially_funded_at] = Time.now.utc
      end
      params
    end
  end
end
