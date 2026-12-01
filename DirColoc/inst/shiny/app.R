# DirColoc 0.2.0 bilingual GUI
# The algorithm itself is sourced from the installed package namespace.
library(shiny)
library(DT)
library(ggplot2)
`%||%` <- function(x, y) if (is.null(x) || length(x) == 0) y else x

tr <- function(en, zh) {
  lang <- getOption("DirColoc.language", "auto")
  if (identical(lang, "zh")) return(zh)
  if (identical(lang, "en")) return(en)
  # Auto mode: follow the OS locale when possible
  loc <- Sys.getlocale("LC_MESSAGES")
  if (grepl("Chinese|zh", loc, ignore.case = TRUE)) zh else en
}

dircoloc_fun <- if ("DirColoc" %in% loadedNamespaces()) {
  getExportedValue("DirColoc", "dircoloc_abf")
} else if (exists("dircoloc_abf", envir = .GlobalEnv, inherits = FALSE)) {
  get("dircoloc_abf", envir = .GlobalEnv)
} else {
  stop("DirColoc core algorithm is not loaded. Install the package or launch via desktop/launch.R.")
}

read_gwas_file <- function(path, name) {
  ext <- tolower(tools::file_ext(name))
  if (ext %in% c("tsv", "txt", "tab")) {
    utils::read.delim(path, check.names = FALSE, stringsAsFactors = FALSE)
  } else {
    utils::read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  }
}

numeric_clean <- function(x, label) {
  y <- suppressWarnings(as.numeric(as.character(x)))
  if (anyNA(y) || any(!is.finite(y))) stop(label, " contains missing or non-numeric values.")
  y
}

harmonise_pair <- function(d1, d2, c1, c2, assume_harmonised = FALSE) {
  a <- data.frame(
    SNP = as.character(d1[[c1$snp]]),
    beta1 = numeric_clean(d1[[c1$beta]], "Trait 1 beta"),
    se1 = numeric_clean(d1[[c1$se]], "Trait 1 SE"),
    stringsAsFactors = FALSE
  )
  b <- data.frame(
    SNP = as.character(d2[[c2$snp]]),
    beta2 = numeric_clean(d2[[c2$beta]], "Trait 2 beta"),
    se2 = numeric_clean(d2[[c2$se]], "Trait 2 SE"),
    stringsAsFactors = FALSE
  )
  if (anyDuplicated(a$SNP) || anyDuplicated(b$SNP)) {
    stop("Duplicate SNP identifiers detected. Resolve duplicates before analysis.")
  }
  if (!is.null(c1$ea) && !is.null(c1$oa) && !is.null(c2$ea) && !is.null(c2$oa)) {
    a$EA1 <- toupper(as.character(d1[[c1$ea]]))
    a$OA1 <- toupper(as.character(d1[[c1$oa]]))
    b$EA2 <- toupper(as.character(d2[[c2$ea]]))
    b$OA2 <- toupper(as.character(d2[[c2$oa]]))
  } else if (!assume_harmonised) {
    stop("Allele columns are missing. Supply EA/OA for both traits, or explicitly confirm that beta directions are already harmonised.")
  }
  z <- merge(a, b, by = "SNP")
  if (nrow(z) == 0) stop("No overlapping SNP identifiers.")
  if (all(c("EA1","OA1","EA2","OA2") %in% names(z))) {
    same <- z$EA1 == z$EA2 & z$OA1 == z$OA2
    flip <- z$EA1 == z$OA2 & z$OA1 == z$EA2
    amb <- paste0(z$EA1, z$OA1) %in% c("AT","TA","CG","GC")
    valid <- (same | flip) & !amb &
      z$EA1 %in% c("A","C","G","T") & z$OA1 %in% c("A","C","G","T")
    z <- z[valid, , drop = FALSE]
    flip2 <- flip[valid]
    z$beta2[flip2] <- -z$beta2[flip2]
  } else {
    z$EA1 <- NA_character_; z$OA1 <- NA_character_
  }
  if (!nrow(z)) stop("No harmonisable SNPs remain. Check allele coding and strand.")
  if (any(z$se1 <= 0) || any(z$se2 <= 0)) stop("Standard errors must be positive.")
  z
}

ui <- fluidPage(
  tags$head(
    tags$title("DirColoc 0.2.0"),
    tags$style(HTML("
      body { background:#f4f7fb; color:#203040; }
      .navbar, .well { background:#173d54 !important; color:white !important; }
      .nav-tabs>li>a { color:#173d54; font-weight:600; }
      .panel { border-radius:10px; }
      .metric { background:white; border:1px solid #dce5ee; border-radius:10px; padding:14px; margin:6px 0; }
      .metric h3 { margin:4px 0; color:#173d54; }
      .small-note { color:#667788; font-size:12px; }
      .btn-primary { background:#1e6b8f; border-color:#1e6b8f; }
      .brand { font-weight:800; color:#173d54; font-size:25px; }
    "))
  ),
  div(class="container-fluid",
      fluidRow(
        column(8, div(class="brand", "DirColoc 0.2.0"),
               div(class="small-note", "Direction-aware Bayesian colocalization | 方向性感知贝叶斯共定位")),
        column(4, div(class="small-note", "Bilingual interface / 中英文双语界面"))
      ),
      hr(),
      tabsetPanel(
        id="tabs",
        tabPanel("1. Data input / 数据导入",
          fluidRow(
            column(6, wellPanel(
              h4("Trait 1 / 性状1"),
              fileInput("file1", "GWAS summary statistics (CSV/TSV) / GWAS汇总统计文件" , accept=c(".csv",".tsv",".txt")),
              textInput("trait1", "Trait 1 name / 性状1名称", "Trait 1"),
              uiOutput("map1")
            )),
            column(6, wellPanel(
              h4("Trait 2 / 性状2"),
              fileInput("file2", "GWAS summary statistics (CSV/TSV) / GWAS汇总统计文件" , accept=c(".csv",".tsv",".txt")),
              textInput("trait2", "Trait 2 name / 性状2名称", "Trait 2"),
              uiOutput("map2")
            ))
          ),
          checkboxInput("assume_harm", "I confirm beta directions are already harmonised if EA/OA columns are not supplied / 若未提供等位基因列，确认 beta 方向已协调", FALSE),
          actionButton("preview", "Validate & preview / 检查并预览", class="btn-primary"),
          verbatimTextOutput("data_status"),
          DTOutput("preview_table")
        ),
        tabPanel("2. Parameters / 参数设置",
          fluidRow(
            column(4, numericInput("sd1", "Prior SD 1", 0.2, min=0.000001)),
            column(4, numericInput("sd2", "Prior SD 2", 0.2, min=0.000001)),
            column(4, numericInput("p1", "p1", 1e-4, min=1e-12))
          ),
          fluidRow(
            column(4, numericInput("p2", "p2", 1e-4, min=1e-12)),
            column(4, numericInput("p12", "p12", 1e-5, min=1e-12)),
            column(4, numericInput("dthr", "Direction threshold", 0.90, min=0.01, max=1))
          ),
          fluidRow(
            column(4, numericInput("sthr", "Sharing threshold", 0.80, min=0.01, max=1))
          ),
          p(class="small-note", "Effect alleles must be harmonised. The current model assumes at most one causal variant per trait per region.")
        ),
        tabPanel("3. Analysis / 运行分析",
          h4("Run analysis / 运行分析"),
          p("Run the original DirColoc 0.1.1 core algorithm without changing its statistical model."),
          actionButton("run", "Run DirColoc / 运行 DirColoc", class="btn-primary"),
          br(), br(),
          verbatimTextOutput("run_status"),
          uiOutput("result_cards")
        ),
        tabPanel("4. Results / 结果展示",
          tabsetPanel(
            tabPanel("Coloc comparison / 方法比较", plotOutput("posterior_plot", height="460px"), verbatimTextOutput("comparison_text")),
            tabPanel("Direction / 方向分解", plotOutput("direction_plot", height="360px")),
            tabPanel("Effect scatter / 效应散点", plotOutput("scatter_plot", height="480px")),
            tabPanel("SNP weights / SNP权重", plotOutput("weight_plot", height="480px")),
            tabPanel("SNP table / SNP结果", DTOutput("snp_table"))
          )
        ),
        tabPanel("5. QC / 质量控制",
          verbatimTextOutput("qc_text"),
          DTOutput("qc_table"),
          p(class="small-note", "QC verifies numerical identities; it does not establish biological validity or resolve multiple causal signals.")
        ),
        tabPanel("6. Export / 结果导出",
          h4("Download results / 下载结果"),
          downloadButton("download_summary", "Regional summary CSV"),
          downloadButton("download_snps", "SNP results CSV"),
          downloadButton("download_report", "Analysis report TXT"),
          downloadButton("download_plot", "Posterior plot PDF")
        ),
        tabPanel("About / 关于",
          h3("DirColoc 0.2.0"),
          p("A bilingual desktop interface for direction-aware Bayesian colocalization."),
          p("核心模型：H4 = H4C + H4D。H4C 表示共享因果变异且效应方向一致；H4D 表示共享因果变异且效应方向相反。"),
          p("Limitations / 局限：requires harmonised effect alleles; assumes independent marginal effect posteriors and at most one causal variant per trait per region.")
        )
      )
  )
)

server <- function(input, output, session) {
  d1 <- reactive({
    req(input$file1)
    read_gwas_file(input$file1$datapath, input$file1$name)
  })
  d2 <- reactive({
    req(input$file2)
    read_gwas_file(input$file2$datapath, input$file2$name)
  })

  make_map_ui <- function(dat, prefix) {
    nms <- names(dat)
    guess <- function(patterns) {
      hit <- nms[grepl(paste(patterns, collapse="|"), nms, ignore.case=TRUE)]
      if (length(hit)) hit[1] else nms[1]
    }
    tagList(
      selectInput(paste0(prefix,"_snp"), "SNP column / SNP列" , choices=nms, selected=guess(c("^snp$","rsid","variant","marker"))),
      selectInput(paste0(prefix,"_beta"), "Beta column / 效应值列" , choices=nms, selected=guess(c("^beta$","effect","b\\b"))),
      selectInput(paste0(prefix,"_se"), "SE column / 标准误列" , choices=nms, selected=guess(c("^se$","stderr","standard.error"))),
      selectInput(paste0(prefix,"_ea"), "Effect allele (optional) / 效应等位基因（可选）" , choices=c("— not supplied —"="", nms), selected=""),
      selectInput(paste0(prefix,"_oa"), "Other allele (optional) / 另一等位基因（可选）" , choices=c("— not supplied —"="", nms), selected="")
    )
  }
  output$map1 <- renderUI({ req(d1()); make_map_ui(d1(), "a") })
  output$map2 <- renderUI({ req(d2()); make_map_ui(d2(), "b") })

  get_config <- function(prefix) {
    list(
      snp=input[[paste0(prefix,"_snp")]],
      beta=input[[paste0(prefix,"_beta")]],
      se=input[[paste0(prefix,"_se")]],
      ea=if (nzchar(input[[paste0(prefix,"_ea")]] %||% "")) input[[paste0(prefix,"_ea")]] else NULL,
      oa=if (nzchar(input[[paste0(prefix,"_oa")]] %||% "")) input[[paste0(prefix,"_oa")]] else NULL
    )
  }

  harmonised <- eventReactive(input$preview, {
    req(d1(), d2())
    harmonise_pair(d1(), d2(), get_config("a"), get_config("b"), input$assume_harm)
  })
  output$data_status <- renderPrint({
    if (is.null(harmonised())) "Upload both files and validate." else {
      cat("Harmonised variants:", nrow(harmonised()), "\n")
      cat("Allele columns:", if ("EA1" %in% names(harmonised()) && !all(is.na(harmonised()$EA1))) "used" else "not supplied; user confirmation required", "\n")
    }
  })
  output$preview_table <- renderDT({
    req(harmonised())
    datatable(head(harmonised(), 20), options=list(scrollX=TRUE, pageLength=10))
  })

  result <- eventReactive(input$run, {
    h <- harmonised()
    validate(need(!is.null(h), "Validate data first."))
    dircoloc_fun(
      beta1=h$beta1, se1=h$se1, beta2=h$beta2, se2=h$se2, snp=h$SNP,
      prior_sd1=input$sd1, prior_sd2=input$sd2,
      p1=input$p1, p2=input$p2, p12=input$p12,
      direction_threshold=input$dthr, sharing_threshold=input$sthr
    )
  })

  output$run_status <- renderPrint({
    if (is.null(result())) "No analysis run yet." else {
      cat("Analysis completed.\n")
      cat("Direction:", result()$direction, "\n")
      cat("Variants:", nrow(result()$snp_results), "\n")
    }
  })
  output$result_cards <- renderUI({
    req(result())
    s <- result()$summary
    fluidRow(
      column(3, div(class="metric", h5("PP.H4"), h3(sprintf("%.6f", s["PP.H4"])))),
      column(3, div(class="metric", h5("PP.H4C"), h3(sprintf("%.4g", s["H4C"])))),
      column(3, div(class="metric", h5("PP.H4D"), h3(sprintf("%.4g", s["H4D"])))),
      column(3, div(class="metric", h5("Direction"), h3(result()$direction)))
    )
  })

  output$posterior_plot <- renderPlot({
    req(result())
    s <- result()$summary
    pp_coloc <- c(H0=unname(s["H0"]), H1=unname(s["H1"]), H2=unname(s["H2"]), H3=unname(s["H3"]), H4=unname(s["H4C"] + s["H4D"]))
    pp_dir <- c(H0=unname(s["H0"]), H1=unname(s["H1"]), H2=unname(s["H2"]), H3=unname(s["H3"]), H4C=unname(s["H4C"]), H4D=unname(s["H4D"]))
    dd <- rbind(
      data.frame(Method="Conventional coloc view / 传统coloc视图", Hypothesis=names(pp_coloc), PP=as.numeric(pp_coloc)),
      data.frame(Method="DirColoc directional view / DirColoc方向性视图", Hypothesis=names(pp_dir), PP=as.numeric(pp_dir))
    )
    ggplot(dd, aes(Hypothesis, PP, fill=Hypothesis)) +
      geom_col(width=.72) + facet_wrap(~Method, scales="free_x", ncol=1) +
      theme_minimal(base_size=13) +
      labs(title="Coloc and DirColoc posterior comparison / 后验概率比较",
           x=NULL, y="Posterior probability / 后验概率")
  })
  output$comparison_text <- renderPrint({
    req(result())
    s <- result()$summary
    cat("Conventional coloc PP.H4 (collapsed H4C + H4D):", signif(s["H4C"] + s["H4D"], 8), "\\n")
    cat("DirColoc PP.H4:", signif(s["PP.H4"], 8), "\\n")
    cat("Absolute difference:", signif(abs((s["H4C"] + s["H4D"]) - s["PP.H4"]), 4), "\\n")
    cat("Note: the conventional five-hypothesis view is derived by collapsing the DirColoc H4C/H4D components; it is not an independent run of the external coloc package.\\n")
  })
  output$direction_plot <- renderPlot({
    req(result())
    s <- result()$summary
    dd <- data.frame(Direction=c("Concordant (H4C)","Discordant (H4D)"),
                     PP=c(s["H4C"],s["H4D"]))
    ggplot(dd, aes(Direction, PP, fill=Direction)) +
      geom_col(width=.6) + theme_minimal(base_size=13) +
      labs(title="Directional decomposition of H4", x=NULL, y="Posterior probability")
  })
  output$scatter_plot <- renderPlot({
    req(result())
    d <- result()$snp_results
    ggplot(d, aes(beta1, beta2, size=SNP.PP.H4, colour=Q.Discordant)) +
      geom_hline(yintercept=0, linetype=2, colour="grey60") +
      geom_vline(xintercept=0, linetype=2, colour="grey60") +
      geom_point(alpha=.75) + theme_minimal(base_size=13) +
      labs(x=input$trait1, y=input$trait2, colour="Discordant probability",
           size="SNP.PP.H4", title="Cross-trait effect direction")
  })
  output$weight_plot <- renderPlot({
    req(result())
    d <- result()$snp_results
    d <- d[order(d$SNP.PP.H4, decreasing=TRUE),]
    d$rank <- seq_len(nrow(d))
    d$cum <- cumsum(d$SNP.PP.H4)
    ggplot(d, aes(rank, SNP.PP.H4)) +
      geom_point(alpha=.7) + geom_line(alpha=.5) +
      theme_minimal(base_size=13) +
      labs(x="SNP rank", y="Conditional SNP.PP.H4",
           title="Shared-causal SNP posterior weights")
  })
  output$snp_table <- renderDT({
    req(result())
    datatable(result()$snp_results, options=list(scrollX=TRUE, pageLength=25))
  })
  qc_results <- reactive({
    req(result())
    x <- result()
    sm <- x$summary
    sr <- x$snp_results
    regional_sum <- sum(sm[c("H0","H1","H2","H3","H4C","H4D")])
    weight_sum <- sum(sr$SNP.PP.H4)
    direction_sum <- sm["Q.Concordant"] + sm["Q.Discordant"]
    h4_split_diff <- abs((sm["H4C"] + sm["H4D"]) - sm["PP.H4"])
    snp_h4c_sum <- sum(sr$PP.H4C.SNP)
    snp_h4d_sum <- sum(sr$PP.H4D.SNP)
    checks <- data.frame(
      Check = c(
        "Regional posterior sum = 1",
        "Q.Concordant + Q.Discordant = 1",
        "PP.H4C + PP.H4D = PP.H4",
        "Conditional SNP weights sum = 1",
        "SNP PP.H4C contributions = regional H4C",
        "SNP PP.H4D contributions = regional H4D"
      ),
      Observed = c(regional_sum, direction_sum, sm["H4C"] + sm["H4D"],
                   weight_sum, snp_h4c_sum, snp_h4d_sum),
      Expected = c(1, 1, sm["PP.H4"], 1, sm["H4C"], sm["H4D"]),
      stringsAsFactors = FALSE
    )
    checks$Absolute_difference <- abs(checks$Observed - checks$Expected)
    checks$Pass <- checks$Absolute_difference < 1e-8
    checks
  })
  output$qc_text <- renderPrint({
    req(qc_results())
    cat("All mathematical checks passed:", all(qc_results()$Pass), "\\n")
    cat("Tolerance: 1e-8\\n")
  })
  output$qc_table <- renderDT({
    req(qc_results())
    datatable(qc_results(), options=list(scrollX=TRUE, pageLength=10))
  })

  output$download_summary <- downloadHandler(
    filename=function() "DirColoc_regional_summary.csv",
    content=function(file) {
      s <- as.data.frame(as.list(result()$summary))
      s$Direction <- result()$direction
      utils::write.csv(s, file, row.names=FALSE)
    }
  )
  output$download_snps <- downloadHandler(
    filename=function() "DirColoc_SNP_results.csv",
    content=function(file) utils::write.csv(result()$snp_results, file, row.names=FALSE)
  )
  output$download_report <- downloadHandler(
    filename=function() "DirColoc_analysis_report.txt",
    content=function(file) {
      con <- file(file, open="wt")
      on.exit(close(con))
      writeLines(c(
        "DirColoc 0.2.0 analysis report",
        paste("Trait 1:", input$trait1),
        paste("Trait 2:", input$trait2),
        paste("Direction:", result()$direction),
        capture.output(print(result()$summary)),
        capture.output(print(qc_results())),
        "Assumptions:",
        result()$assumptions
      ), con)
    }
  )
  output$download_plot <- downloadHandler(
    filename=function() "DirColoc_posterior.pdf",
    content=function(file) {
      grDevices::pdf(file, width=8, height=5)
      s <- result()$summary
      dd <- data.frame(Hypothesis=names(s)[1:6], PP=as.numeric(s[1:6]))
      print(ggplot(dd, aes(Hypothesis, PP, fill=Hypothesis)) + geom_col() + theme_minimal())
      grDevices::dev.off()
    }
  )
}

shinyApp(ui, server)
