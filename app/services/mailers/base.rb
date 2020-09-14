module Mailers
  class Base
    class << self
      def do_not_email_list
        []
      end
    end
  end
end
