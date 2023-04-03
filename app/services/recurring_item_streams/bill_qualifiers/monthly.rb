module RecurringItemStreams
  module BillQualifiers
    class Monthly < Base
      EXCLUSION_PERCENT = 0.5

      def qualifies?
        return true if in_default_allowed_categories?
        return false unless trans.count === 3
        return false if high_category_exclusions?

        qualified_monthly_date_distance?
      end

      def in_default_allowed_categories?
        trans.detect do |t|
          (
            WHITELIST_CATEGORIES.include?(t.category.name) ||
              WHITELIST_CATEGORIES.include?(t.original_category)
          )
        end.present?
      end

      def high_category_exclusions?
        cat_exclusion = []
        trans.map do |t|
          cat_exclusion <<
            (
              (
                EXCLUDED_CATEGORIES.include?(t.category.name) ||
                  EXCLUDED_CATEGORIES.include?(t.original_category)
              )
            )
        end

        exclusion_percent =
          if cat_exclusion.present?
            exc_ct = cat_exclusion.select { |t| t == true }.count
            exc_ct.to_f / cat_exclusion.count
          else
            0
          end

        exclusion_percent >= EXCLUSION_PERCENT
      end

      def qualified_monthly_date_distance?
        date_one, date_two, date_three = trans.map(&:occurred_at).sort

        # if theyre all in the same month, no go.
        if [date_one.month, date_two.month, date_three.month].uniq.count == 1
          return false
        end

        # if the date_two transaction isnt within a normal monthly bill range
        if !date_two.between?(date_one + 2.weeks, date_one + 1.month + 1.week)
          return false
        end

        # if the date_three transaction isnt within a normal monthly bill range
        if !date_three.between?(date_two + 2.weeks, date_two + 1.month + 1.week)
          return false
        end

        # it checks out.
        return true
      end
    end
  end
end
