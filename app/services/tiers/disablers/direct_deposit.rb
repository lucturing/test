module Tiers
  module Disablers
    class DirectDeposit
      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
      end

      def process
        if ENV['SERVER_ENV'] == 'production'
          return true # disable for now
        end
        return unless obj.is_a?(Account)

        Tiers::Enablers::DirectDeposit::FEATURES.map do |feature|
          obj.bank_features.find_by(name: feature).disable!
        end

        obj.owners.map do |owner|
          ActivityEvent.create(
            user: owner,
            event: Activity::Vip::Disabled::EVENT,
            meta: {
              account_id: obj.id,
              team_id: obj.team&.id
            }
          )
        end
      end
    end
  end
end
