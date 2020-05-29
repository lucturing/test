module Goals
  class Creator
    attr_accessor :data_obj,
                  :user,
                  :goal,
                  :errors,
                  :skip_autosave_validation_check

    def initialize(data:, user:, skip_autosave_validation_check: false)
      @skip_autosave_validation_check = skip_autosave_validation_check
      @data_obj =
        OpenStruct.new(
          data.merge(
            user_ids: [user.id, user&.partner&.id].compact, creator_id: user.id
          )
        )
      @user = user
      @errors = []
      build
      self
    end

    def create
      validate_autosave

      if errors.empty?
        goal.save
        if !goal.persisted?
          goal.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        end
      end
      goal
    end

    def validate_autosave
      return if !skip_autosave_validation_check && !goal.autosave
      freq = goal.auto_frequency

      unless goal.auto_frequency.present?
        @errors << { field: 'auto_frequency', error: 'must be present' }
      end
      unless goal.auto_day_one.present?
        @errors << { field: 'auto_day_one', error: 'must be present' }
      end

      if freq.in?(%w[weekly every_other_week]) &&
           !goal.auto_day_one.between?(1, 7)
        validate_day_of_week(:auto_day_one)
      else
        validate_day_of_month(:auto_day_one)
      end

      return if @errors.present?

      if freq == 'semi_monthly'
        validate_day_of_month(:auto_day_two)
      elsif freq == 'semi_yearly'
        validate_day_of_month(:auto_day_two)
        validate_month(:auto_month_one)
        validate_month(:auto_month_two)
      elsif freq == 'yearly'
        validate_month(:auto_month_one)
      end
      self
    end

    def validate_day_of_week(field)
      if goal.send(field).present?
        unless goal.send(field).between?(1, 7)
          @errors << { field: field.to_s, error: 'must be between 1 and 7' }
        end
      else
        @errors << { field: field.to_s, error: 'must be present' }
      end
    end

    def validate_day_of_month(field)
      if goal.send(field).present?
        unless goal.send(field).between?(1, 31)
          @errors << { field: field.to_s, error: 'must be between 1 and 31' }
        end
      else
        @errors << { field: field.to_s, error: 'must be present' }
      end
    end

    def validate_month(field)
      if goal.send(field).present?
        unless goal.send(field).between?(1, 12)
          @errors << { field: field.to_s, error: 'must be between 1 and 12' }
        end
      else
        @errors << { field: field.to_s, error: 'must be present' }
      end
    end

    private

    def build
      @goal = Goal.new(data_obj.to_h)
      @goal.auto_frequency = goal.auto_frequency&.downcase
      if goal.autosave
        goal.auto_start_date = Time.now.utc unless goal.auto_start_date # in case it didnt get set
      end
      goal.target_amount_in_cents = 0 if goal.target_amount_in_cents.nil?
    end
  end
end
