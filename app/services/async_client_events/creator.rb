module AsyncClientEvents
  class Creator
    attr_reader :user, :obj_id, :obj_type, :name, :target

    def initialize(user:, obj_id: nil, obj_type: nil, name:, target: 'user')
      @user = user
      @obj_id = obj_id
      @obj_type = obj_type
      @name = name
      @target = target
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
          data: {
            obj_type: obj_type,
            obj_id: obj_id
          }
        )
    end

    def obj
      if target_type == Goal.name
        user.subaccounts.find_by(id: target_id)
      elsif target_type == BillReserve.name
        user.subaccounts.find_by(id: target_id)
      else
        nil
      end
    end
  end
end
