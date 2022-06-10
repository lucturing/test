module Comparators
  class String
    MAX_DISTANCE_PERC = 0.2
    MIN_OCCURRENCE_PERC = 0.7
    MIN_JACCARD_PERC = 0.7
    MIN_FUZZY_PERC = 0.97
    PASS_MIN = 2

    class << self
      def mostly_match?(a, b)
        full_results(a, b).count(true) >= PASS_MIN
      end

      def partial_match?(a, b)
        full_results(a, b).count(true) > 0
      end

      def full_results(a, b)
        longest_length = a.length > b.length ? a.length : b.length
        [
          (value_for(a, b, :word_presence) >= MIN_OCCURRENCE_PERC),
          (
            value_for(a, b, :levenshtein).to_f / longest_length <=
              MAX_DISTANCE_PERC
          ),
          (value_for(a, b, :jaccard) >= MIN_JACCARD_PERC),
          (value_for(a, b, :fuzzy_match) >= MIN_FUZZY_PERC)
        ]
      end

      def value_for(a, b, calc_type = :word_presence)
        send(calc_type, a, b)
      end

      # Array of unique words longer than 1 character
      def words(str)
        str.gsub(/[a-zA-Z]{2,}/).map(&:downcase).uniq.sort
      end

      def word_presence(a, b)
        a_word = words(a)
        b_word = words(b)

        longer, shorter =
          if a_word.length > b_word.length
            [a.downcase, b_word]
          else
            [b.downcase, a_word]
          end
        occ_count = 0
        shorter.map { |word| occ_count += 1 if longer.include?(word) }
        occ_count.to_f / shorter.count
      end

      def fuzzy_match(a, b)
        # set prefix weighting to maximum value
        ::JaroWinkler.distance(a, b, ignore_case: true, weight: 0.25)
      end

      def jaccard(a, b)
        # Calculate intersection between sets
        intersection = (words(a) & words(b)).size

        # ... and union
        union = (words(a) | words(b)).size
        begin
          (intersection.to_f / union.to_f)
        rescue StandardError
          0.0
        end
      end

      def levenshtein(a, b)
        a, b = a.downcase, b.downcase
        costs = Array(0..b.length) # i == 0
        (1..a.length).each do |i|
          costs[0], nw = i, i - 1 # j == 0; nw is lev(i-1, j)
          (1..b.length).each do |j|
            costs[j], nw =
              [
                costs[j] + 1,
                costs[j - 1] + 1,
                a[i - 1] == b[j - 1] ? nw : nw + 1
              ].min,
              costs[j]
          end
        end
        costs[b.length]
      end
    end
  end
end
