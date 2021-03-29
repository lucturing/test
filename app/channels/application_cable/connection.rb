module ApplicationCable
  class Connection < ActionCable::Connection::Base
    include AuthenticateUser

    identified_by :current_user

    def connect
      authenticate!
      self.current_user = @current_user
    rescue AuthenticateUser::InvalidHeader
      reject_unauthorized_connection
    end

    def disconnect
      # Any cleanup work needed when the cable connection is cut.
    end
  end
end
