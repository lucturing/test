module HiddenTemple
  class Base
    def online?
      ENV['HT_ENABLED'] == 'true'
    end

    def client
      @client ||= Client.new
    end
  end
end
