module Goals
  class Creator
    attr_reader :data_obj,
                :user,
                :goal,
                :errors,
                :skip_autosave_validation_check,
                :xfer_creator

    def initialize(data:, user:, skip_autosave_validation_check: false)
      @skip_autosave_validation_check = skip_autosave_validation_check
      @data_obj = OpenStruct.new(data.merge(creator_id: user.id))
      @user = user
      @errors = []
    end

    def goal
      @goal ||=
        Goal.new(
          nickname: data_obj.nickname,
          emoji: data_obj.emoji,
          purpose: data_obj.goal_type || data_obj.purpose,
          target_amount_in_cents: data_obj.target_amount_in_cents,
          target_date: data_obj.target_date,
          creator: user,
          account: goal_source_account
        )
    end

    def goal_source_account
      if data_obj.account_id
        user.accounts.find_by(id: data_obj.account_id) || user.accounts.first
      else
        user.accounts.first
      end
    end

    def create
      return false if goal.persisted?

      if errors.empty?
        goal.save
        unless goal.persisted?
          goal
            .errors
            .messages
            .map do |attr, value|
              @errors << { field: attr.to_s, error: value.join(', ') }
            end
        end

        setup_autosave if data_obj.autosave
      end
      goal
    end

    def setup_autosave
      if !goal.persisted? || goal.incoming_recurring_transfers.present?
        return false
      end
      @xfer_creator =
        RecurringTransfers::Creator.new(
          data: {
            to_id: goal.id,
            to_type: goal.class.to_s,
            from_id: data_obj.auto_from_id,
            from_type: data_obj.auto_from_type,
            amount_in_cents: data_obj.auto_amount_in_cents,
            frequency: data_obj.auto_frequency,
            day_one: data_obj.auto_day_one,
            month_one: data_obj.auto_month_one,
            day_two: data_obj.auto_day_two,
            month_two: data_obj.auto_month_two
          },
          user: user,
          no_notify: true
        )
      xfer_creator.create
      goal.reload
    end
  end
end
