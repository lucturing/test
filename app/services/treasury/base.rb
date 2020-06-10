module Treasury
  class Base
    def client
      @client ||= Client.new
    end
  end
end
