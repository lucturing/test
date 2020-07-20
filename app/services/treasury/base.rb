module Treasury
  class Base
    def self.client
      Client.new
    end

    def client
      @client ||= Client.new
    end
  end
end
