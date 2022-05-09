module Goals
  class FundingNotifier
    attr_reader :goal

    def initialize(goal:)
      @goal = goal
    end

    def process
      if goal.target_amount_in_cents.to_i > 0 && goal.funded_perc >= 100 &&
           !goal.funded_full_at
        goal.mark_complete
        arch = Goals::Archiver.new(goal: goal, user: goal.creator)
        if goal.autosave_after_completed == false
          arch.cancel_pending_transfers
          arch.cancel_recurring_transfers
        end
        goal.users.map do |user|
          ActivityEvent.create(
            event: Activity::Goals::TargetReached::EVENT,
            user: user,
            meta: {
              id: goal.id
            }
          )
        end
        goal.update(
          funded_full_at: Time.now.utc,
          funded_three_quarters_at:
            goal.funded_three_quarters_at || Time.now.utc,
          funded_half_at: goal.funded_half_at || Time.now.utc,
          funded_quarter_at: goal.funded_quarter_at || Time.now.utc
        )
      elsif goal.funded_perc >= 75 && !goal.funded_three_quarters_at
        goal.users.map do |user|
          ActivityEvent.create(
            event: Activity::Goals::MilestoneReached::EVENT,
            user: user,
            meta: {
              id: goal.id
            }
          )
        end
        goal.update(
          funded_three_quarters_at: Time.now.utc,
          funded_half_at: goal.funded_half_at || Time.now.utc,
          funded_quarter_at: goal.funded_quarter_at || Time.now.utc
        )
      elsif goal.funded_perc >= 50 && !goal.funded_half_at
        goal.users.map do |user|
          ActivityEvent.create(
            event: Activity::Goals::MilestoneReached::EVENT,
            user: user,
            meta: {
              id: goal.id
            }
          )
        end
        goal.update(
          funded_half_at: Time.now.utc,
          funded_quarter_at: goal.funded_quarter_at || Time.now.utc
        )
      elsif goal.funded_perc >= 25 && !goal.funded_quarter_at
        goal.users.map do |user|
          ActivityEvent.create(
            event: Activity::Goals::MilestoneReached::EVENT,
            user: user,
            meta: {
              id: goal.id
            }
          )
        end
        goal.update(funded_quarter_at: Time.now.utc)
      end
    end
  end
end
