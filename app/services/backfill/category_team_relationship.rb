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
      update_rules
    end

    def backfill_categories
      relationships.find_each do |rel|
        teams = valid_teams.where(members: { id: rel.user_ids })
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
                  team.new_or_existing_category(name: n)
                end
          end
        if teams.map { |t| t.categories.count }.uniq.length != 1
          problem_teams << team.id
        end
      end
    end

    def update_transaction_categorization
      Tran
        .includes(:category, account: { team: :categories })
        .joins(:category, account: :team)
        .where('categories.team_id != teams.id')
        .where(accounts: { status: 'open' })
        .find_each do |tran|
          name = tran.category.name
          correct_cat = tran.account.team.new_or_existing_category(name: name)
          if correct_cat.nil?
            problem_teams << tran.id
            next
          end
          tran.update_columns(category_id: correct_cat&.id)
        end
    end

    def update_rules
      Rule
        .where(rule_type: 'category', deleted_at: nil)
        .find_each do |rule|
          accounts = rule.accounts.includes(:team).open
          next if accounts.blank?

          original_category = rule.result_object

          if original_category.blank?
            # Bad rule, go away
            rule.update(deleted_at: Time.current)
            next
          end

          team = accounts.first.team
          next if original_category.team == team

          new_category =
            team.new_or_existing_category(
              name: original_category.name,
              grouping: original_category.grouping
            )

          next if new_category.blank?

          rule.update(effect: { category_id: new_category.id })
        end
    end

    private

    def valid_teams
      @valid_teams ||=
        Team
          .active
          .joins(:members, :accounts)
          .where(accounts: { status: 'open' })
    end
  end
end
