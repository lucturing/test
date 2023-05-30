module PaydayInstances
  class Expirer
    attr_reader :payday_instance

    def initialize(payday_instance:)
      @payday_instance = payday_instance
    end

    def process
      unless payday_instance.pending? && payday_instance.processed_at.nil?
        return false
      end
      payday_instance.update(status: PaydayInstance::EXPIRED)
      payday_instance.paycheck_rule.create_payday_instances
      send_notifications
    end

    def send_notifications
      # TODO: need copy for expiry event
      # payday_instance
      #   .paycheck
      #   .account
      #   .users
      #   .each do |user|
      #     ActivityEvent.create(
      #       event: ???,
      #       user: user,
      #       meta: {
      #         async: true,
      #         payday_id: payday_instance.id,
      #         team_id: payday_instance.paycheck.account.team.id
      #       }
      #     )
      #   end
    end
  end
end
