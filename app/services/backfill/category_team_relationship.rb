module Backfill
  class CategoryTeamRelationship
    attr_reader :relationships, :problem_teams, :problem_trans

    def initialize(relationships = nil)
      rels =
        relationships ||
          Relationship
            .joins(primary_user: :accounts)
            .where(primary_user: { accounts: { status: 'open' } })
            .distinct
      @relationships = rels.includes(:categories)
      @problem_teams = []
      @problem_trans = []
    end

    def process
      backfill_categories
      update_transaction_categorization
    end

    def backfill_categories
      time_a = Time.current

      relationships.find_each do |rel|
        teams =
          Team
            .active
            .joins(:members, :accounts)
            .where(members: { id: rel.user_ids })
            .where(accounts: { status: 'open' })
        team_id = teams.joint.last&.id || teams.last&.id
        next if team_id.nil?

        rel.categories.find_each do |cat|
          cat.update!(team_id: team_id)
        rescue ActiveRecord::RecordNotUnique
          nil
        end

        next if teams.count == 1

        teams
          .where.not(id: team_id)
          .each do |team|
            attrs =
              rel
                .categories
                .pluck(:custom, :grouping, :hashtag, :name)
                .map do |c, g, h, n|
                  team.categories.find_or_create_by(
                    custom: c,
                    grouping: g,
                    hashtag: h,
                    name: n
                  )
                rescue ActiveRecord::RecordNotUnique
                  team.categories.find_by(name: n)
                end
          end
        if teams.map { |t| t.categories.count }.uniq.length != 1
          problem_teams << team.id
        end
      end
      time_b = Time.current
      puts "@#@#@#@#
      DONEZO: #{time_b - time_a} seconds
      @#@#@#@#"
    end

    def update_transaction_categorization
      time_a = Time.current
      Tran
        .includes(:category, account: { team: :categories })
        .joins(:category, account: :team)
        .where('categories.team_id != teams.id')
        .where(accounts: { status: 'open' })
        .find_each do |tran|
          name = tran.category.name
          correct_cat = tran.account.team.categories.find_by(name: name)
          if correct_cat.nil?
            problem_teams << tran.id
            next
          end
          tran.update_columns(category_id: correct_cat&.id)
        end
      time_b = Time.current
      puts "@#@#@#@#
      DONEZO: #{time_b - time_a} seconds
      @#@#@#@#"
    end
  end
end
