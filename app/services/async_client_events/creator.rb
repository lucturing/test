module AsyncClientEvents
  class Creator
    attr_reader :user, :obj_id, :obj_type, :name, :target, :data

    def initialize(
      user:,
      obj_id: nil,
      obj_type: nil,
      name:,
      target: 'user',
      data: {}
    )
      @user = user
      @obj_id = obj_id
      @obj_type = obj_type
      @name = name
      @target = target
      @data = data
    end

    def process
      event.save ? event : nil
    end

    def event
      @event ||=
        AsyncClientEvent.new(
          user_id: user.id,
          name: name,
          target: target,
          obj: obj,
          data:
            (
              begin
                data.merge({ obj_type: obj_type, obj_id: obj_id })
              rescue StandardError
                { obj_type: obj_type, obj_id: obj_id }
              end
            )
        )
    end

    def obj
      if obj_type == Goal.name
        user.subaccounts.find_by(id: obj_id)
      elsif obj_type == BillReserve.name
        user.subaccounts.find_by(id: obj_id)
      else
        nil
      end
    end
  end
end
