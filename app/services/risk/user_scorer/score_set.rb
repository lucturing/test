module Risk
  module UserScorer
    class ScoreSet
      attr_reader :user

      def initialize(user:)
        @user = user
      end

      def latest_person_application
        @latest_person_application ||=
          if user.account_applications.last
            user.account_applications.last.person_applications.find_by(
              user: user
            )
          else
            user.person_applications.last
          end
      end

      def kyc_data
        @kyc_data ||= latest_person_application&.kyc_datum&.alloy_full || {}
      end

      def sardine_data
        @sardine_data ||= user.risk_datum.last&.result || {}
      end

      # keys in this array should match to the field name
      # on the user_risk_score model
      def scores
        return { has_kyc_data: false } unless kyc_data.present?

        @scores ||=
          source_data.merge(
            has_kyc_data: true,
            account_age_score: account_age_score,
            dispute_count: dispute_count,
            id_analytics_score: id_analytics_score,
            phone_number_score: phone_number_score,
            email_score: email_score,
            reason_code_score: reason_code_score,
            sardine_user_score: sardine_user_score,
            socure_30_score: socure_30_score,
            raw: raw
          )
      end

      def raw
        {}
      end

      def source_data
        @source_data ||=
          {
            phone_match: kyc_data.dig('matching', 'phone', 'matched').present?,
            oldest_account_created_at:
              user.accounts.order(:created_at).first&.created_at,
            email_match: kyc_data.dig('matching', 'email', 'matched').present?,
            id_analytics_id_score:
              kyc_data.dig(
                'diligence',
                'fraud',
                'sources',
                'ID Analytics ID Score',
                'raw_score'
              )&.to_i,
            socure_raw_score:
              kyc_data.dig(
                'diligence',
                'fraud',
                'sources',
                'Socure 30',
                'raw_score'
              ),
            socure_reasons:
              kyc_data.dig(
                'formatted_responses',
                'Socure 30',
                'data',
                'reasonCodes'
              ) || [],
            id_analytics_reasons:
              kyc_data.dig(
                'formatted_responses',
                'ID Analytics ID Score',
                'data',
                'reason_codes'
              ) || [],
            sardine_user_risk: sardine_data.dig('level')
          }
      end

      def account_age_score
        return 3 unless source_data[:oldest_account_created_at]
        if source_data[:oldest_account_created_at] <
             6.months.ago.beginning_of_day
          1
        elsif source_data[:oldest_account_created_at] <
              3.months.ago.beginning_of_day
          2
        else
          3
        end
      end

      def dispute_count
        CxComplaint
          .where('tag ilike ?', '%dispute%')
          .where(requester_id: user.id)
          .count
      end

      def id_analytics_score
        return 3 unless source_data[:id_analytics_id_score]
        if source_data[:id_analytics_id_score] < 500
          1
        elsif source_data[:id_analytics_id_score] < 724
          2
        else
          3
        end
      end

      def email_score
        source_data[:email_match] ? 1 : 3
      end

      def phone_number_score
        source_data[:phone_match] ? 1 : 3
      end

      def reason_code_score
        reasons =
          (source_data[:id_analytics_reasons] + source_data[:socure_reasons])
            .map(&:to_s)
            .map(&:downcase)
        ct = 0
        %w[r604 r639 r563 594 641 r561 628 593].map do |reason|
          ct += reasons.count { |r| r == reason }
        end
        ct
      end

      def sardine_user_score
        return 3 unless source_data[:sardine_user_risk]
        if source_data[:sardine_user_risk] == 'low'
          1
        elsif source_data[:sardine_user_risk] == 'medium'
          2
        else
          3
        end
      end

      def socure_30_score
        return 3 unless source_data[:socure_raw_score]
        if source_data[:socure_raw_score] < 0.7
          1
        elsif source_data[:socure_raw_score] < 0.899
          2
        else
          3
        end
      end
    end
  end
end
