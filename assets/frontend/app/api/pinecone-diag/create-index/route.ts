import { NextResponse } from 'next/server';
import { QdrantAdapter } from '@/lib/qdrant-adapter';

/**
 * Create Qdrant collection API endpoint
 * POST /api/pinecone-diag/create-index
 */
export async function POST() {
  try {
    // Get the Qdrant service instance
    const qdrantService = QdrantAdapter.getInstance();
    
    // Force re-initialization to create the collection
    (qdrantService as any).initialized = false;
    await qdrantService.initialize();
    
    // Check if initialization was successful by getting stats
    const stats = await qdrantService.getStats();
    
    return NextResponse.json({
      success: true,
      message: 'Qdrant collection created successfully',
      totalVectorCount: stats.totalVectorCount || 0
    });
  } catch (error) {
    console.error('Error creating Qdrant collection:', error);
    
    return NextResponse.json(
      { 
        success: false,
        error: `Failed to create Qdrant collection: ${error instanceof Error ? error.message : String(error)}`
      },
      { status: 500 }
    );
  }
} 