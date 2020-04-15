module Goals
  class Creator
    attr_reader :data, :user, :goal, :errors

    def initialize(data:, user:)
      @data = OpenStruct.new(data)
      @user = user
      @errors = []
    end

    def create
      @goal = Goal.new(data)
      validate_autosave
    end

    def validate_autosave
      return unless goal.autosave
      @errors << { field: 'auto_frequency', 'must be set' } unless data.auto_frequency.present?
      return
        goal.auto_start_date = Time.now.utc unless goal.auto_start_date # in case it didnt get sent
        goal.auto_frequency = data.auto_frequency.downcase

        if goal.auto_frequency == 'monthly' && data.auto_day_one.present?
          goal.auto_day_one = data.auto_day_one
        else

        end
      end
    end
  end
end