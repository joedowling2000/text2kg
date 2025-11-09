/**
 * Qdrant adapter that provides Pinecone-compatible interface
 * Allows using Qdrant as a drop-in replacement for Pinecone on ARM64
 */

// Define types for Qdrant requests and responses
interface QdrantPoint {
  id: string | number;
  vector: number[];
  payload?: Record<string, any>;
}

interface QdrantSearchResult {
  id: string | number;
  score: number;
  payload?: Record<string, any>;
}

interface QdrantSearchResponse {
  result: QdrantSearchResult[];
}

export interface DocumentSearchResult {
  id: string;
  score: number;
  metadata?: Record<string, any>;
}

export class QdrantAdapter {
  private dimension: number = 384; // Dimension for MiniLM-L6-v2
  private static instance: QdrantAdapter;
  private initialized: boolean = false;
  private collectionName: string = 'entity-embeddings';
  private hostUrl: string;
  private isInitializing = false;
  
  private constructor() {
    // Connect to Qdrant
    const host = process.env.QDRANT_HOST || 'qdrant';
    const port = process.env.QDRANT_PORT || '6333';
    
    this.hostUrl = `http://${host}:${port}`;
    
    console.log(`Initializing Qdrant adapter with host: ${this.hostUrl}`);
  }
  
  public static getInstance(): QdrantAdapter {
    if (!QdrantAdapter.instance) {
      QdrantAdapter.instance = new QdrantAdapter();
    }
    return QdrantAdapter.instance;
  }
  
  public isInitialized(): boolean {
    return this.initialized;
  }
  
  /**
   * Initialize Qdrant collection
   */
  public async initialize(): Promise<void> {
    if (this.initialized || this.isInitializing) {
      return;
    }

    this.isInitializing = true;
    
    try {
      console.log(`Initializing Qdrant collection: ${this.collectionName}`);
      
      // Check if collection exists
      const collectionsResponse = await fetch(`${this.hostUrl}/collections`);
      if (!collectionsResponse.ok) {
        throw new Error(`Failed to connect to Qdrant: ${collectionsResponse.statusText}`);
      }
      
      const collections = await collectionsResponse.json();
      const collectionExists = collections.result.collections.some(
        (c: any) => c.name === this.collectionName
      );
      
      if (!collectionExists) {
        // Create collection with cosine similarity
        const createResponse = await fetch(`${this.hostUrl}/collections/${this.collectionName}`, {
          method: 'PUT',
          headers: {
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            vectors: {
              size: this.dimension,
              distance: 'Cosine'
            }
          })
        });
        
        if (!createResponse.ok) {
          const error = await createResponse.text();
          throw new Error(`Failed to create Qdrant collection: ${error}`);
        }
        
        console.log(`Created Qdrant collection: ${this.collectionName}`);
      } else {
        console.log(`Qdrant collection already exists: ${this.collectionName}`);
      }
      
      this.initialized = true;
      console.log('Qdrant adapter initialized successfully');
    } catch (error) {
      console.error('Error initializing Qdrant:', error);
      throw error;
    } finally {
      this.isInitializing = false;
    }
  }
  
  /**
   * Store embeddings in Qdrant (Pinecone-compatible interface - accepts Maps or arrays)
   */
  public async storeEmbeddings(
    embeddings: { id: string; values: number[]; metadata?: Record<string, any> }[] | Map<string, number[]>,
    textContent?: string | Map<string, string>
  ): Promise<void> {
    if (!this.initialized) {
      await this.initialize();
    }
    
    // Convert Map format to array format if needed
    let points: QdrantPoint[];
    
    if (embeddings instanceof Map) {
      // Map format
      if (!embeddings || embeddings.size === 0) {
        console.warn('No embeddings provided to store');
        return;
      }
      
      console.log(`Storing ${embeddings.size} embeddings in Qdrant`);
      
      points = [];
      for (const [id, vector] of embeddings.entries()) {
        const payload: Record<string, any> = {};
        if (textContent instanceof Map && textContent.has(id)) {
          payload.text = textContent.get(id);
        }
        points.push({ id, vector, payload });
      }
    } else {
      // Array format
      if (!embeddings || embeddings.length === 0) {
        console.warn('No embeddings provided to store');
        return;
      }
      
      console.log(`Storing ${embeddings.length} embeddings in Qdrant`);
      
      points = embeddings.map(emb => ({
        id: emb.id,
        vector: emb.values,
        payload: emb.metadata || {}
      }));
    }
    
    try {
      // Upsert points
      const response = await fetch(`${this.hostUrl}/collections/${this.collectionName}/points`, {
        method: 'PUT',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          points
        })
      });
      
      if (!response.ok) {
        const error = await response.text();
        throw new Error(`Failed to store embeddings: ${error}`);
      }
      
      console.log(`Successfully stored ${points.length} embeddings in Qdrant`);
    } catch (error) {
      console.error('Error storing embeddings in Qdrant:', error);
      throw error;
    }
  }
  
  /**
   * Store embeddings with metadata (Pinecone-compatible interface with Maps)
   */
  public async storeEmbeddingsWithMetadata(
    embeddings: Map<string, number[]>,
    textContent: Map<string, string>,
    metadata: Map<string, any>
  ): Promise<void> {
    if (!this.initialized) {
      await this.initialize();
    }

    try {
      const points: QdrantPoint[] = [];
      
      // Convert Maps to Qdrant format
      for (const [key, embedding] of embeddings.entries()) {
        const point: QdrantPoint = {
          id: key,
          vector: embedding,
          payload: {
            text: textContent.get(key) || '',
            ...(metadata.get(key) || {})
          }
        };
        points.push(point);
      }
      
      // Upsert points
      const response = await fetch(`${this.hostUrl}/collections/${this.collectionName}/points`, {
        method: 'PUT',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          points
        })
      });
      
      if (!response.ok) {
        const error = await response.text();
        throw new Error(`Failed to store embeddings with metadata: ${error}`);
      }
      
      console.log(`Successfully stored ${points.length} embeddings with metadata in Qdrant`);
    } catch (error) {
      console.error('Error storing embeddings with metadata in Qdrant:', error);
      throw error;
    }
  }
  
  /**
   * Find similar entities (Pinecone-compatible interface)
   */
  public async findSimilarEntities(
    queryEmbedding: number[],
    topK: number = 10
  ): Promise<string[]> {
    if (!this.initialized) {
      await this.initialize();
    }
    
    try {
      const response = await fetch(`${this.hostUrl}/collections/${this.collectionName}/points/search`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          vector: queryEmbedding,
          limit: topK,
          with_payload: false
        })
      });
      
      if (!response.ok) {
        const error = await response.text();
        throw new Error(`Failed to search Qdrant: ${error}`);
      }
      
      const data: QdrantSearchResponse = await response.json();
      return data.result.map(r => String(r.id));
    } catch (error) {
      console.error('Error searching Qdrant:', error);
      throw error;
    }
  }
  
  /**
   * Find similar entities with metadata (Pinecone-compatible interface)
   */
  public async findSimilarEntitiesWithMetadata(
    queryEmbedding: number[],
    topK: number = 10
  ): Promise<DocumentSearchResult[]> {
    if (!this.initialized) {
      await this.initialize();
    }
    
    try {
      const response = await fetch(`${this.hostUrl}/collections/${this.collectionName}/points/search`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          vector: queryEmbedding,
          limit: topK,
          with_payload: true
        })
      });
      
      if (!response.ok) {
        const error = await response.text();
        throw new Error(`Failed to search Qdrant: ${error}`);
      }
      
      const data: QdrantSearchResponse = await response.json();
      return data.result.map(r => ({
        id: String(r.id),
        score: r.score,
        metadata: r.payload
      }));
    } catch (error) {
      console.error('Error searching Qdrant with metadata:', error);
      throw error;
    }
  }
  
  /**
   * Search documents (Pinecone-compatible interface)
   */
  public async searchDocuments(
    queryEmbedding: number[],
    topK: number = 5,
    filter?: Record<string, any>
  ): Promise<DocumentSearchResult[]> {
    return this.findSimilarEntitiesWithMetadata(queryEmbedding, topK);
  }

  /**
   * Get collection statistics (Pinecone-compatible interface)
   */
  public async getStats(): Promise<{
    totalVectorCount: number;
    averageQueryTime: number;
    averageRelevanceScore: number;
    httpHealthy: boolean;
    source: string;
  }> {
    try {
      const response = await fetch(`${this.hostUrl}/collections/${this.collectionName}`);
      if (!response.ok) {
        throw new Error(`Failed to get Qdrant stats: ${response.statusText}`);
      }
      
      const data = await response.json();
      const pointsCount = data.result?.points_count || 0;
      
      return {
        totalVectorCount: pointsCount,
        averageQueryTime: 0, // Qdrant doesn't track this
        averageRelevanceScore: 0, // Qdrant doesn't track this
        httpHealthy: true,
        source: 'qdrant'
      };
    } catch (error) {
      console.error('Error getting Qdrant stats:', error);
      return {
        totalVectorCount: 0,
        averageQueryTime: 0,
        averageRelevanceScore: 0,
        httpHealthy: false,
        source: 'error'
      };
    }
  }
}
