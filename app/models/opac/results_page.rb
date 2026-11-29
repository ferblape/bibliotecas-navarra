module Opac
  class ResultsPage
    def initialize(html, page: 1)
      @html = html
      @document = Nokogiri::HTML(html)
      @page = page
    end

    def results
      return single_result if record_page?
      raise UnexpectedPage, "Not a search result" unless results_page?

      Results.new(records: @document.css("li.c-docs_unit").map { record(it) }, total:, page: @page)
    end

    private
      # A search with a single result shows that record instead of a list of results.
      def record_page?
        @document.at_css("p.c-docs_marc") && !@document.at_css("li.c-docs_unit")
      end

      def single_result
        Results.new(records: [ RecordPage.new(@html).record.with(copies: []) ], total: 1, page: @page)
      end

      def results_page?
        @document.at_css("li.c-docs_unit") || @document.at_xpath("//*[contains(text(), 'NO recupera resultados')]")
      end

      # The paginator reads "1 / 10 de 11"; a search without results has no paginator.
      def total
        @document.at_css("p.c-paginator_count")&.text.to_s[/de (\d+)/, 1].to_i
      end

      def record(node)
        Record.new(
          **MarcFields.new(node).record_fields,
          publication: node.at_xpath(".//dt[normalize-space()='Editorial:']/following-sibling::dd")&.text&.squish,
          material: node.at_css(".c-docs_mat i[title]")&.[]("title")
        )
      end
  end
end
