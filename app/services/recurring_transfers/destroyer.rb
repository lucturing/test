module RecurringTransfers
  class Destroyer
    FAIL_LIMIT = 3

    attr_reader :rt, :user

    def initialize(recurring_transfer:, user: nil)
      @rt = recurring_transfer
      @user = user
    end

    def process
      rt.update(deleted_at: Time.current, deleted_by_id: user&.id)
      rt.transfers.unprocessed.map(&:destroy)
      deactivate_automations
      true
    end

    def deactivate_automations
      Automation
        .where(source: rt)
        .find_each do |automation|
          Automations::Destroyer.new(automation: automation, editor: user)
            .process
        end
    end

    def should_cancel_from_failures?
      last_statuses =
        rt
          .transfers
          .processed
          .order(processed_at: :desc)
          .last(FAIL_LIMIT)
          .select do |x|
            x.status.in?([Transfer::ERRORED_STATUS, Transfer::RETURNED_STATUS])
          end
          .map(&:status)
      last_statuses.count == FAIL_LIMIT
    end
  end
end
