module CheckDeposits
  class Updater
    attr_accessor :obj

    def initialize(check_deposit:)
      @obj = check_deposit
    end

    def tp_data
      @tp_data ||=
        # if HiddenTemple::Client.online?
        #   OpenStruct.new(
        #     HiddenTemple::CheckDeposit.new(check_deposit: obj).retrieve
        #   )
        # else
        obj.upstream_data
      # end
    end

    # if the check deposit was created in the last 5 mins, we're still waiting on initial errors from
    # CheckAlt and TP. Using 5 mins to allow for user uploading check images time.
    def newly_created?
      (Time.current - 5.minutes) < obj.created_at
    end

    def process
      previous_status = obj.tp_status

      return false unless tp_data && tp_data['status'].present?

      obj.tp_status = tp_data['status']
      obj.amount_in_cents = (BigDecimal(tp_data['amount']) * 100).to_i
      obj.tp_error = tp_data['error']
      obj.sent_at = Time.current if obj.tp_status == 'sent' && !obj.sent_at

      obj.save
      obj.update_release_status
      return true if obj.no_error_notify

      if previous_status != 'error' && obj.tp_status == 'error'
        unless newly_created?
          ikey =
            begin
              IdempotencyKey.create(
                key: "check-deposit-submitted-#{obj.id}",
                location: self.class.name
              )
            rescue ActiveRecord::RecordNotUnique
              nil
            end
          if ikey&.persisted?
            ActivityEvent.create(
              user: obj.creator,
              event: Activity::CheckDeposits::DepositError::EVENT,
              meta: {
                id: obj.id
              }
            )
          end
        end
        CheckDeposits::Responders::AccountLockChecker.new(check_deposit: obj)
          .process
      elsif previous_status != 'returned' && obj.tp_status == 'returned'
        ikey =
          begin
            IdempotencyKey.create(
              key: "check-deposit-returned-#{obj.id}",
              location: self.class.name
            )
          rescue ActiveRecord::RecordNotUnique
            nil
          end
        if ikey&.persisted?
          ActivityEvent.create(
            user: obj.creator,
            event: Activity::CheckDeposits::ReturnedError::EVENT,
            meta: {
              id: obj.id
            }
          )
        end
      elsif previous_status != 'submitted' && obj.tp_status == 'submitted' &&
            !obj.notifications_sent_at
        ikey =
          begin
            IdempotencyKey.create(
              key: "check-deposit-submitted-#{obj.id}",
              location: self.class.name
            )
          rescue ActiveRecord::RecordNotUnique
            nil
          end
        if ikey&.persisted?
          ActivityEvent.create(
            user: obj.creator,
            event: Activity::CheckDeposits::Submitted::EVENT,
            meta: {
              id: obj.id
            }
          )
          obj.update(notifications_sent_at: Time.current)
        end
      end
    end
  end
end
