module Features
  module Disablers
    class AdditionalOwners
      attr_reader :owner

      def initialize(owner:)
        @owner = owner
      end

      def process
        return false unless owner.is_a?(Team)
        Invitation
          .where(account: owner.accounts)
          .not_full_claimed
          .each do |invitation|
            invitation.update(
              deleted_at: Time.current,
              deleter: Admin.system_account
            )
          end
      end
    end
  end
end
