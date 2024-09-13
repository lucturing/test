class BackfillSamRating < ActiveRecord::Migration[7.0]
  def change
    Comment.where.not(cx_rating: nil).find_each do |comment|
      rating = if comment.cx_rating == -1
                 'dangerously bad'
               elsif comment.cx_rating == 0
                 'bad'
               elsif comment.cx_rating == 1
                 'good'
               end
      comment.update(sam_rating: rating)

      if comment.external_api_log
        comment.external_api_log.update(
          response_data: comment.external_api_log.response_data.merge(
            sam_rating: rating
          )
        )
      end
    end
  end
end
