module Heimdall
  class Session
    class << self
      def create(email:, password:)
        Client.post(
          resource: '/sessions',
          data: {
            email: email,
            password: password
          }
        )
      end
    end
  end
end
