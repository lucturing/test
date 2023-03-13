module Tiers
  module Disablers
    class DirectDeposit
      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
      end

      def process
        return unless obj.is_a?(Account)

        Tiers::Enablers::DirectDeposit::FEATURES.map do |feature|
          obj.bank_features.find_by(name: feature).disable!
        end

        obj.update_card_limits

        obj.owners.each do |owner|
          Referrals::Vip.new(user: owner, team: obj.team).disable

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
