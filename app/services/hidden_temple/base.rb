module HiddenTemple
  class Base
    def online?
      ENV['HT_ENABLED'] == 'true'
    end

    def client
      @client ||= HiddenTemple::Client.new
    end
  end
end
