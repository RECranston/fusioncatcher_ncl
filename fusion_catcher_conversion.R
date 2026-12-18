library(parallel)

# reads in data output from fusion catcher, subsets out the important columns 

# locate files
read.dir <- "/path/to/input/"
input.files <- dir(read.dir)[grep("-fusion-genes.txt", dir(read.dir))]
out.dir <- "/path/to/output/"

# make file names for saving later
file.names <- gsub("_final-list_candidate-fusion-genes\\.txt", "", input.files)

# read in fusion_catcher data- get relevant columns and sort
data.input <- mclapply(input.files, mc.cores = 20, function(x){
  
  # x = input.files[1]
  
  # read in
  temp.data <- read.table(paste0(read.dir, x), header = TRUE, sep = "\t")
  
  my_col_names <- c("Gene_1_symbol(5end)", "Gene_2_symbol(3end)", "Fusion_description", "Counts_of_common_mapping_reads", "Spanning_pairs",
                    "Spanning_unique_reads", "Longest_anchor_found", "Fusion_finding_method", "Fusion_point_for_gene_1(5end)", 
                    "Fusion_point_for_gene_2(3end)", "Gene_1_id(5end)", "Gene_2_id(3end)", "Exon_1_id(5end)", "Exon_2_id(3end)",
                    "Fusion_sequence", "Predicted_effect")
      
  
  
  # set column names and assign empty dataframe if no data
  if (nrow(temp.data) == 0) {
    
    temp.data <- t(data.frame(rep(NA, length(my_col_names))))
    temp.data <- as.data.frame(temp.data)
    rownames(temp.data) <- NULL  
    colnames(temp.data) <- my_col_names
    
  } else {
    
    colnames(temp.data) <- my_col_names
    
  }
  
  # reorder for readability
  temp.data <- temp.data[,c("Gene_1_symbol(5end)", "Gene_2_symbol(3end)", "Fusion_point_for_gene_1(5end)", "Fusion_point_for_gene_2(3end)",
                            "Counts_of_common_mapping_reads", "Spanning_pairs", "Spanning_unique_reads", "Longest_anchor_found", 
                            "Fusion_finding_method",  "Gene_1_id(5end)", "Gene_2_id(3end)", "Exon_1_id(5end)", "Exon_2_id(3end)",
                            "Predicted_effect", "Fusion_description", "Fusion_sequence" )]


  # write out
  temp.name <- gsub("_final-list_candidate-fusion-genes.txt", "", x)
  temp.name <- paste0(temp.name, "_fusion_catcher")
  
  write.csv(temp.data, file = paste0(out.dir, "/", temp.name, ".csv"), row.names = FALSE)
  
  return(temp.data)
  
})
