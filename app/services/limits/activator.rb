module Limits
  class Activator
    attr_reader :params, :limit_restriction, :errors

    def initialize(params:, limit_restriction:, limited_object:)
      @params = OpenStruct.new(params)
      @limit_restriction = limit_restriction
      @limited_object = limited_object
      @errors = []
    end

    def process
      if limit_restriction.save
        active_existing_limits_for_object.map do |lr|
          unless lr.deactivate!
            errors <<
              {
                field: "existing-#{lr.id}",
                error: 'Could not deactivate existing limit'
              }
          end
        end
        if errors.present?
          limit_restriction.destroy
          return nil
        end

        if limit_restriction.activate!
          return true
        else
          last_lr =
            limited_object.limit_restrictions.where(
              limit_type: params.limit_type
            ).order(activated_at: :desc).last

          if last_lr.reactivate!
            limit_restriction.destroy
            errors <<
              {
                field: 'limited_object_id',
                error:
                  'limit creation failed and rollback to last limit was successful'
              }
          else
            ErrorLog.create(
              location: 'Limits::Creator',
              message:
                'limit restriction activate failed and last limit could not be reactivated',
              source: last_lr,
              data: params.to_h
            )
            errors <<
              {
                field: 'limited_object_id',
                error:
                  'limit creation failed and rollback could not occur, admin has been notified'
              }
          end
        end
      else
        limit_restriction.errors.messages.map do |attr, value|
          @errors << { field: attr.to_s, error: value.join(', ') }
        end
      end
    end

    def active_existing_limits_for_object
      @active_existing_limits_for_object ||=
        LimitRestriction.where(
          limited_object: limited_object, limit_type: params.limit_type
        ).active
    end

    def activate!
      return false if activate_on > Date.today
      return false if deactivated_at
      return false if deactivate_on <= Date.today
      limit_restriction.update(activated_at: activated_at || Time.current)
    end

    def deactivate!
      return false if !activated_at
      limit_restriction.update(deactivated_at: deactivated_at || Time.current)
    end

    def reactivate!
      return false if !deactivated_at
      # to do log this interaction
      limit_restriction.update(deactivated_at: nil)
    end
  end
end
