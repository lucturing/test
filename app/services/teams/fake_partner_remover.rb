module Teams
  class FakePartnerRemover
    attr_reader :team

    def initialize(team:)
      @team = team
    end

    def fp
      @fp ||= team.members.select { |m| m.email.includes?('fake-partner-') }
    end

    # This severs all the data connections to the fake partner
    # but doesnt delete the user object - we may need it
    # for referential integrity.
    def process
      fp.team_memberships.destroy_all
      fp.account_ownerships.destroy_all
      fp.account_applications.map do |aa|
        aa.user_ids = aa.user_ids - [fp.id.to_s]
        aa.save
      end
    end
  end
end
