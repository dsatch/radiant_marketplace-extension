module RadiantMarketplace
  # The marketplace's search, sorting and paging, moved unchanged from
  # AdvertsController#index_params and #pagination_params so they can be
  # tested on their own. The results are the same find and paginate
  # options the controller passed to Rails, for the port to turn into a
  # query.
  #
  # Search: every word of the query must appear (anywhere, any case the
  # database matches) in at least one of FIELDS. Sorting: by date, newest
  # first, unless another known order is asked for. Paging: eight to a
  # page.
  module AdvertSearch
    FIELDS = %w[categories
                title
                body
                supplier_of
                buyer_of
                services
                readers.website
                timber_for_sale
                timber_species
                business_description
                readers.organisation
                readers.name
                readers.description
                readers.physical_address
                readers.post_line1
                readers.post_line2
                readers.region].freeze

    # As in the old code, "title" sorts Z to A and "title_reversed" A to Z.
    ORDERS = { 'title'          => 'adverts.title DESC',
               'date'           => 'adverts.updated_at DESC',
               'title_reversed' => 'adverts.title ASC',
               'date_reversed'  => 'adverts.updated_at ASC' }.freeze

    PER_PAGE = 8

    # The old index_params, given params[:query] and params[:sort].
    def self.find_options(query: nil, sort: nil)
      find_options = {}
      unless blank?(query)
        fields = FIELDS
        terms = query.split(' ')
        query = terms.map{ |term| fields.map { |field| "#{field} LIKE ?" }.join(" OR ")}.join(") AND (")
        query = "("+query+")"
        values = terms.map{ |term| ["%#{term}%"] * fields.size }.flatten
        find_options[:conditions] = [query, *values]
      end
      order_options = ORDERS
      if order_options[sort]
        find_options[:order] = order_options[sort]
      else
        find_options[:order] = order_options['date']
      end
      find_options
    end

    # The old pagination_params, given params[:page].
    def self.pagination(page: nil)
      find_options = {}
      if page and page.to_i > 0
        find_options[:page] = page
      else
        find_options[:page] = 1
      end
      find_options[:per_page] = PER_PAGE
      find_options
    end

    # Rails' blank? for the values a query parameter can have.
    def self.blank?(value)
      value.nil? || value.to_s.strip.empty?
    end
    private_class_method :blank?
  end
end
